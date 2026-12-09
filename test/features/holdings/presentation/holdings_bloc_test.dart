import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/versioned_json_storage.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_bloc.dart';
import 'package:trading_app/features/holdings/presentation/holdings_sort.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_state.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';
import 'package:trading_app/feed/feed_config.dart';
import 'package:trading_app/feed/price_repository.dart';
import 'package:trading_app/feed/quote.dart';
import 'package:trading_app/feed/stock_catalog.dart';

class _FakePriceRepo implements PriceRepository {
  _FakePriceRepo(Map<String, Quote> initial)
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
  group('HoldingsBloc', () {
    test('defaults to pnlDesc and reacts to portfolio stream updates', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = PortfolioRepository(SharedPreferencesJsonStorage(prefs))..load();
      addTearDown(repo.dispose);

      final bloc = HoldingsBloc(portfolioRepository: repo);
      addTearDown(bloc.close);

      expect(bloc.state.sortBy, HoldingsSortBy.pnlDesc);
      expect(bloc.state.holdings, isEmpty);

      bloc.add(const HoldingsSortChanged(HoldingsSortBy.symbolAsc));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.sortBy, HoldingsSortBy.symbolAsc);

      await repo.save(
        PortfolioState(
          wallet: const Wallet(balance: Money.fromRupees(900000)),
          holdings: {
            'TCS': const Holding(
              symbol: 'TCS',
              qty: 10,
              invested: Money.fromRupees(41000),
            ),
          },
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.holdings.length, 1);
    });
  });

  group('sortHoldings & ThrottledHoldingsOrderController', () {
    const holdings = [
      Holding(symbol: 'RELIANCE', qty: 10, invested: Money.fromRupees(29500)),
      Holding(symbol: 'TCS', qty: 10, invested: Money.fromRupees(41000)),
      Holding(symbol: 'INFY', qty: 10, invested: Money.fromRupees(18500)),
    ];

    test('sorts by pnlDesc, symbolAsc, and valueDesc accurately', () {
      final priceRepo = _FakePriceRepo({
        'RELIANCE': const Quote(
          symbol: 'RELIANCE',
          ltp: Money.fromRupees(3150), // +2,000 P&L, 31,500 val
          prevClose: Money.fromRupees(2950),
        ),
        'TCS': const Quote(
          symbol: 'TCS',
          ltp: Money.fromRupees(4200), // +1,000 P&L, 42,000 val
          prevClose: Money.fromRupees(4100),
        ),
        'INFY': const Quote(
          symbol: 'INFY',
          ltp: Money.fromRupees(1800), // -500 P&L, 18,000 val
          prevClose: Money.fromRupees(1850),
        ),
      });
      addTearDown(priceRepo.dispose);

      expect(
        sortHoldings(holdings, HoldingsSortBy.pnlDesc, priceRepo.latest)
            .map((h) => h.symbol),
        ['RELIANCE', 'TCS', 'INFY'],
      );
      expect(
        sortHoldings(holdings, HoldingsSortBy.symbolAsc, priceRepo.latest)
            .map((h) => h.symbol),
        ['INFY', 'RELIANCE', 'TCS'],
      );
      expect(
        sortHoldings(holdings, HoldingsSortBy.valueDesc, priceRepo.latest)
            .map((h) => h.symbol),
        ['TCS', 'RELIANCE', 'INFY'],
      );
    });

    test('throttles tick-triggered re-sorting to at most once per second', () async {
      final priceRepo = _FakePriceRepo({
        'RELIANCE': const Quote(
          symbol: 'RELIANCE',
          ltp: Money.fromRupees(3000), // +500
          prevClose: Money.fromRupees(2950),
        ),
        'TCS': const Quote(
          symbol: 'TCS',
          ltp: Money.fromRupees(4120), // +200
          prevClose: Money.fromRupees(4100),
        ),
        'INFY': const Quote(
          symbol: 'INFY',
          ltp: Money.fromRupees(1850), // 0
          prevClose: Money.fromRupees(1850),
        ),
      });
      addTearDown(priceRepo.dispose);

      var now = DateTime(2026, 12, 10, 12, 0, 0);
      final controller = ThrottledHoldingsOrderController(
        priceRepository: priceRepo,
        clock: () => now,
      );
      addTearDown(controller.dispose);

      controller.configure(holdings: holdings, sortBy: HoldingsSortBy.pnlDesc);
      expect(controller.orderedSymbols, ['RELIANCE', 'TCS', 'INFY']);

      // 200ms later: TCS jumps to +1000 P&L, surpassing RELIANCE (+500),
      // but throttle window (<1s) defers re-sort.
      now = now.add(const Duration(milliseconds: 200));
      priceRepo.setQuote('TCS', const Money.fromRupees(4200));
      expect(controller.orderedSymbols, ['RELIANCE', 'TCS', 'INFY']);

      // After the 1-second throttle window expires, trailing timer runs re-sort.
      now = now.add(const Duration(milliseconds: 850));
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(controller.orderedSymbols, ['TCS', 'RELIANCE', 'INFY']);
    });
  });
}
