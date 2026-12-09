import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/versioned_json_storage.dart';
import 'package:trading_app/features/holdings/presentation/holding_row.dart';
import 'package:trading_app/features/holdings/presentation/holdings_screen.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_state.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';
import 'package:trading_app/feed/feed_config.dart';
import 'package:trading_app/feed/price_repository.dart';
import 'package:trading_app/feed/quote.dart';
import 'package:trading_app/feed/stock_catalog.dart';

class _TestPriceRepo implements PriceRepository {
  _TestPriceRepo(Map<String, Quote> initial)
      : _quotes = {
          for (final entry in initial.entries)
            entry.key: ValueNotifier<Quote>(entry.value),
        };

  final Map<String, ValueNotifier<Quote>> _quotes;
  final ValueNotifier<FeedConfig> _config =
      ValueNotifier<FeedConfig>(const FeedConfig());

  void setQuote(String symbol, Money ltp) {
    final notifier = _quotes[symbol]!;
    notifier.value = notifier.value.copyWith(ltp: ltp);
  }

  @override
  List<StockInfo> get stocks => StockCatalog.stocks;

  @override
  ValueListenable<FeedConfig> get config => _config;

  @override
  Quote latest(String symbol) => _quotes[symbol]!.value;

  @override
  ValueListenable<Quote> quoteOf(String symbol) => _quotes[symbol]!;

  @override
  void pause() {}

  @override
  void resume() {}

  @override
  void setTicksPerSecondPerStock(int ticksPerSecondPerStock) {}

  @override
  void dispose() {
    _config.dispose();
    for (final n in _quotes.values) {
      n.dispose();
    }
  }
}

void main() {
  Future<PortfolioRepository> createPortfolioRepo([PortfolioState? initial]) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = PortfolioRepository(SharedPreferencesJsonStorage(prefs))..load();
    if (initial != null) {
      await repo.save(initial);
    }
    return repo;
  }

  Widget wrapHoldings({
    required PriceRepository priceRepo,
    required PortfolioRepository portfolioRepo,
    ValueChanged<String>? onSelectStock,
    VoidCallback? onExploreMarket,
    MediaQueryData? mediaQuery,
  }) {
    Widget child = MultiRepositoryProvider(
      providers: [
        RepositoryProvider<PriceRepository>.value(value: priceRepo),
        RepositoryProvider<PortfolioRepository>.value(value: portfolioRepo),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: HoldingsScreen(
          onSelectStock: onSelectStock,
          onExploreMarket: onExploreMarket,
        ),
      ),
    );
    if (mediaQuery != null) {
      child = MediaQuery(data: mediaQuery, child: child);
    }
    return child;
  }

  group('HoldingsScreen', () {
    testWidgets('shows zeroed summary and empty state with Explore Market CTA', (
      tester,
    ) async {
      final priceRepo = _TestPriceRepo({
        'RELIANCE': const Quote(
          symbol: 'RELIANCE',
          ltp: Money.fromRupees(2950),
          prevClose: Money.fromRupees(2950),
        ),
      });
      final portfolioRepo = await createPortfolioRepo();
      addTearDown(priceRepo.dispose);
      addTearDown(portfolioRepo.dispose);

      var exploreTapped = false;
      await tester.pumpWidget(
        wrapHoldings(
          priceRepo: priceRepo,
          portfolioRepo: portfolioRepo,
          onExploreMarket: () => exploreTapped = true,
        ),
      );

      expect(find.text('0 stocks'), findsOneWidget);
      expect(find.text('₹0.00'), findsNWidgets(2));
      expect(find.text('₹0.00 (0.00%)'), findsOneWidget);
      expect(find.text('No holdings yet'), findsOneWidget);

      await tester.tap(find.text('Explore Market'));
      expect(exploreTapped, isTrue);
    });

    testWidgets('displays live P&L synchronized with summary, sorts, opens orders and ticket', (
      tester,
    ) async {
      final priceRepo = _TestPriceRepo({
        'TCS': const Quote(
          symbol: 'TCS',
          ltp: Money.fromRupees(4200),
          prevClose: Money.fromRupees(4100),
        ),
        'INFY': const Quote(
          symbol: 'INFY',
          ltp: Money.fromRupees(1800),
          prevClose: Money.fromRupees(1850),
        ),
      });
      final portfolioRepo = await createPortfolioRepo(
        PortfolioState(
          wallet: const Wallet(balance: Money.fromRupees(940500)),
          holdings: {
            'TCS': const Holding(
              symbol: 'TCS',
              qty: 10,
              invested: Money.fromRupees(41000),
            ),
            'INFY': const Holding(
              symbol: 'INFY',
              qty: 10,
              invested: Money.fromRupees(18500),
            ),
          },
          orders: [
            Order(
              id: 'ORD-1',
              symbol: 'TCS',
              side: OrderSide.buy,
              qty: 10,
              price: const Money.fromRupees(4100),
              executedAt: DateTime(2026, 12, 10, 10, 0, 0),
            ),
          ],
        ),
      );
      addTearDown(priceRepo.dispose);
      addTearDown(portfolioRepo.dispose);

      String? selectedSymbol;
      await tester.pumpWidget(
        wrapHoldings(
          priceRepo: priceRepo,
          portfolioRepo: portfolioRepo,
          onSelectStock: (s) => selectedSymbol = s,
        ),
      );

      expect(find.text('2 stocks'), findsOneWidget);
      // Invested = 41,000 + 18,500 = 59,500; Current = 42,000 + 18,000 = 60,000; P&L = +500 (+0.84%) ▲
      expect(find.text('₹59,500.00'), findsOneWidget);
      expect(find.text('₹60,000.00'), findsOneWidget);
      expect(find.text('+₹500.00 (+0.84%) ▲'), findsOneWidget);

      // Default sort is P&L desc -> TCS (+1,000) above INFY (-500).
      final tcsYBefore = tester.getTopLeft(find.byKey(const ValueKey('TCS'))).dy;
      final infyYBefore = tester.getTopLeft(find.byKey(const ValueKey('INFY'))).dy;
      expect(tcsYBefore, lessThan(infyYBefore));

      // Switch sort to Symbol -> INFY above TCS.
      await tester.tap(find.text('Symbol'));
      await tester.pump();
      final tcsYAfter = tester.getTopLeft(find.byKey(const ValueKey('TCS'))).dy;
      final infyYAfter = tester.getTopLeft(find.byKey(const ValueKey('INFY'))).dy;
      expect(infyYAfter, lessThan(tcsYAfter));

      // Live tick updates both row and summary synchronously.
      priceRepo.setQuote('TCS', const Money.fromRupees(4300));
      await tester.pump();
      expect(find.text('₹61,000.00'), findsOneWidget);
      expect(find.text('+₹1,500.00 (+2.52%) ▲'), findsOneWidget);

      // Tap row opens ticket.
      await tester.tap(find.byKey(const ValueKey('TCS')));
      expect(selectedSymbol, 'TCS');

      // Open Orders sheet from AppBar.
      await tester.tap(find.byTooltip('Recent orders'));
      await tester.pumpAndSettle();
      expect(find.text('Recent orders'), findsOneWidget);
      expect(find.text('1 order'), findsOneWidget);
      expect(find.text('BUY'), findsOneWidget);
      expect(find.text('₹41,000.00'), findsOneWidget);
    });

    testWidgets('handles large text scale without overflow', (tester) async {
      final priceRepo = _TestPriceRepo({
        'RELIANCE': const Quote(
          symbol: 'RELIANCE',
          ltp: Money.fromRupees(2950),
          prevClose: Money.fromRupees(2950),
        ),
      });
      final portfolioRepo = await createPortfolioRepo(
        PortfolioState(
          wallet: const Wallet(balance: Money.fromRupees(970500)),
          holdings: {
            'RELIANCE': const Holding(
              symbol: 'RELIANCE',
              qty: 10,
              invested: Money.fromRupees(29500),
            ),
          },
        ),
      );
      addTearDown(priceRepo.dispose);
      addTearDown(portfolioRepo.dispose);

      await tester.pumpWidget(
        wrapHoldings(
          priceRepo: priceRepo,
          portfolioRepo: portfolioRepo,
          mediaQuery: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(2.0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(HoldingRow), findsOneWidget);
    });
  });
}
