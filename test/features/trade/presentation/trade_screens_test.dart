import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/versioned_json_storage.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/trade/presentation/order_confirmation_screen.dart';
import 'package:trading_app/features/trade/presentation/trade_ticket_screen.dart';
import 'package:trading_app/feed/mock_feed.dart';
import 'package:trading_app/feed/price_repository.dart';

void main() {
  Future<(MockFeed, PortfolioRepository)> createDeps() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final priceRepo = MockFeed(random: Random(2));
    final portfolioRepo = PortfolioRepository(SharedPreferencesJsonStorage(prefs))
      ..load();
    return (priceRepo, portfolioRepo);
  }

  Widget wrapTicket({
    required PriceRepository priceRepo,
    required PortfolioRepository portfolioRepo,
    required Widget child,
    MediaQueryData? mediaQuery,
  }) {
    Widget tree = MultiRepositoryProvider(
      providers: [
        RepositoryProvider<PriceRepository>.value(value: priceRepo),
        RepositoryProvider<PortfolioRepository>.value(value: portfolioRepo),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: child,
      ),
    );
    if (mediaQuery != null) {
      tree = MediaQuery(data: mediaQuery, child: tree);
    }
    return tree;
  }

  group('TradeTicketScreen', () {
    testWidgets('updates order value live, validates inline, and executes buy order', (
      tester,
    ) async {
      final (priceRepo, portfolioRepo) = await createDeps();
      addTearDown(priceRepo.dispose);
      addTearDown(portfolioRepo.dispose);

      OrderConfirmationArgs? executedArgs;
      await tester.pumpWidget(
        wrapTicket(
          priceRepo: priceRepo,
          portfolioRepo: portfolioRepo,
          child: TradeTicketScreen(
            symbol: 'RELIANCE',
            onOrderExecuted: (args) => executedArgs = args,
          ),
        ),
      );

      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('₹2,950.00'), findsAtLeastNWidgets(2));
      expect(find.text('₹10,00,000.00'), findsOneWidget);
      expect(find.text('Buy RELIANCE'), findsOneWidget);

      // Stepper increments to 2 -> Order value ₹5,900.00.
      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.pump();
      expect(find.text('₹5,900.00'), findsOneWidget);

      // Fractional quantity shows inline error and disables submit.
      await tester.enterText(find.byType(TextField), '1.5');
      await tester.pump();
      expect(find.text('Enter a whole number'), findsOneWidget);
      final disabledBtn = tester.widget<ElevatedButton>(
        find.byType(ElevatedButton),
      );
      expect(disabledBtn.onPressed, isNull);

      // Over-balance buy shows Insufficient balance.
      await tester.enterText(find.byType(TextField), '400');
      await tester.pump();
      expect(find.text('Insufficient balance'), findsOneWidget);

      // Valid quantity 10 executes buy and calls onOrderExecuted.
      await tester.enterText(find.byType(TextField), '10');
      await tester.pump();
      expect(find.text('₹29,500.00'), findsOneWidget);

      await tester.tap(find.text('Buy RELIANCE'));
      await tester.pumpAndSettle();

      expect(executedArgs, isNotNull);
      expect(executedArgs!.order.qty, 10);
      expect(executedArgs!.updatedBalance, const Money.fromRupees(970500));
    });

    testWidgets('switches to Sell and validates held shares', (tester) async {
      final (priceRepo, portfolioRepo) = await createDeps();
      addTearDown(priceRepo.dispose);
      addTearDown(portfolioRepo.dispose);

      await tester.pumpWidget(
        wrapTicket(
          priceRepo: priceRepo,
          portfolioRepo: portfolioRepo,
          child: const TradeTicketScreen(symbol: 'TCS'),
        ),
      );

      await tester.tap(find.text('Sell'));
      await tester.pump();

      expect(find.text('Sell TCS'), findsOneWidget);
      expect(find.text('Held shares'), findsOneWidget);
      expect(find.text('You hold only 0 shares'), findsOneWidget);

      final submitBtn = tester.widget<ElevatedButton>(
        find.byType(ElevatedButton),
      );
      expect(submitBtn.onPressed, isNull);
    });

    testWidgets('handles large text scale on small screens without overflow', (
      tester,
    ) async {
      final (priceRepo, portfolioRepo) = await createDeps();
      addTearDown(priceRepo.dispose);
      addTearDown(portfolioRepo.dispose);

      await tester.pumpWidget(
        wrapTicket(
          priceRepo: priceRepo,
          portfolioRepo: portfolioRepo,
          mediaQuery: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(2.0),
          ),
          child: const TradeTicketScreen(symbol: 'BHARTIARTL'),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('OrderConfirmationScreen', () {
    testWidgets('displays order receipt and triggers Done callback', (
      tester,
    ) async {
      var doneTapped = false;
      final order = Order(
        id: 'ORD-241209004819',
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        qty: 10,
        price: const Money.fromRupees(2945, 60),
        executedAt: DateTime(2026, 12, 10, 14, 22, 8),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: OrderConfirmationScreen(
            args: OrderConfirmationArgs(
              order: order,
              updatedBalance: const Money.fromRupees(82994),
            ),
            onDone: () => doneTapped = true,
          ),
        ),
      );

      expect(find.text('Order executed'), findsOneWidget);
      expect(find.text('NSE Market Order · #ORD-241209004819'), findsOneWidget);
      expect(find.text('BUY'), findsOneWidget);
      expect(find.text('RELIANCE (NSE)'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('₹2,945.60'), findsOneWidget);
      expect(find.text('₹29,456.00'), findsOneWidget);
      expect(find.text('14:22:08'), findsOneWidget);
      expect(find.text('₹82,994.00'), findsOneWidget);

      await tester.tap(find.text('Done'));
      expect(doneTapped, isTrue);
    });
  });
}
