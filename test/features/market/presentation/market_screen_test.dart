import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/widgets/stock_quote_row.dart';
import 'package:trading_app/features/market/presentation/market_screen.dart';
import 'package:trading_app/feed/mock_feed.dart';
import 'package:trading_app/feed/price_repository.dart';
import 'package:trading_app/feed/quote.dart';
import 'package:trading_app/feed/stock_catalog.dart';

Widget _wrapMarket(
  PriceRepository repo, {
  ValueChanged<String>? onSelectStock,
  MediaQueryData? mediaQuery,
}) {
  Widget child = RepositoryProvider<PriceRepository>.value(
    value: repo,
    child: MaterialApp(
      theme: AppTheme.dark,
      home: MarketScreen(onSelectStock: onSelectStock),
    ),
  );
  if (mediaQuery != null) {
    child = MediaQuery(data: mediaQuery, child: child);
  }
  return child;
}

void main() {
  testWidgets('displays all 10 NSE stocks and routes taps with symbol', (
    tester,
  ) async {
    final feed = MockFeed(random: Random(1));
    addTearDown(feed.dispose);

    String? selectedSymbol;
    await tester.pumpWidget(
      _wrapMarket(feed, onSelectStock: (s) => selectedSymbol = s),
    );

    for (final stock in StockCatalog.stocks) {
      await tester.scrollUntilVisible(
        find.text(stock.symbol),
        120,
        scrollable: find.byType(Scrollable),
      );
      expect(find.text(stock.symbol), findsOneWidget);
    }

    await tester.scrollUntilVisible(
      find.text('RELIANCE'),
      -120,
      scrollable: find.byType(Scrollable),
    );
    await tester.tap(find.text('RELIANCE'));
    expect(selectedSymbol, 'RELIANCE');
  });

  testWidgets('updates only the ticked stock row and preserves sibling state', (
    tester,
  ) async {
    final scheduled = <VoidCallback>[];
    final feed = MockFeed(
      random: Random(7),
      scheduleFrame: scheduled.add,
    );
    addTearDown(feed.dispose);

    await tester.pumpWidget(_wrapMarket(feed));

    // Generate 2 ticks: hits RELIANCE (index 0) and TCS (index 1).
    feed.generateTicks(2);
    // Clear pending and explicitly test single-symbol update by replacing only TCS:
    scheduled.clear();

    final tcsNotifier = feed.quoteOf('TCS') as ValueNotifier<Quote>;
    final tcsBefore = tcsNotifier.value;
    final relianceBefore = feed.latest('RELIANCE');

    tcsNotifier.value = tcsBefore.copyWith(ltp: const Money.fromRupees(4115));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));

    // TCS displays updated price and flashes; RELIANCE row remains transparent & untouched.
    expect(find.text('₹4,115.00'), findsOneWidget);
    expect(find.text('₹2,950.00'), findsOneWidget);
    expect(feed.latest('RELIANCE'), relianceBefore);

    final relianceMaterial = tester.widget<Material>(
      find.descendant(
        of: find.byKey(const ValueKey('RELIANCE')),
        matching: find.byType(Material),
      ),
    );
    final tcsMaterial = tester.widget<Material>(
      find.descendant(
        of: find.byKey(const ValueKey('TCS')),
        matching: find.byType(Material),
      ),
    );
    expect(relianceMaterial.color, Colors.transparent);
    expect(tcsMaterial.color, isNot(Colors.transparent));

    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('debug tick-rate sheet switches presets and toggles pause', (
    tester,
  ) async {
    final feed = MockFeed(random: Random(3));
    addTearDown(feed.dispose);

    await tester.pumpWidget(_wrapMarket(feed));

    expect(find.text('NSE · LIVE'), findsOneWidget);

    await tester.tap(find.text('NSE · LIVE'));
    await tester.pumpAndSettle();

    expect(find.text('Feed tick rate'), findsOneWidget);
    for (final preset in ['1/s', '2/s', '5/s', '10/s', '50/s']) {
      expect(find.text(preset), findsOneWidget);
    }

    await tester.tap(find.text('50/s'));
    await tester.pump();
    expect(feed.config.value.ticksPerSecondPerStock, 50);
    expect(find.text('500 ticks/sec total · 10 stocks'), findsOneWidget);
    expect(find.text('NSE · 50/s'), findsOneWidget);

    await tester.tap(find.text('Pause feed'));
    await tester.pump();
    expect(feed.config.value.paused, isTrue);
    expect(find.text('Resume feed'), findsOneWidget);
    expect(find.text('NSE · PAUSED'), findsOneWidget);

    await tester.tap(find.text('Resume feed'));
    await tester.pump();
    expect(feed.config.value.paused, isFalse);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Feed tick rate'), findsNothing);
  });

  testWidgets('handles large text scale without overflow', (tester) async {
    final feed = MockFeed(random: Random(4));
    addTearDown(feed.dispose);

    await tester.pumpWidget(
      _wrapMarket(
        feed,
        mediaQuery: const MediaQueryData(
          size: Size(360, 640),
          textScaler: TextScaler.linear(2.0),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(StockQuoteRow), findsWidgets);
  });
}
