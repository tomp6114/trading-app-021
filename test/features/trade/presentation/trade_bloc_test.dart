import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/versioned_json_storage.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_state.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';
import 'package:trading_app/features/trade/presentation/bloc/trade_bloc.dart';
import 'package:trading_app/feed/feed_config.dart';
import 'package:trading_app/feed/price_repository.dart';
import 'package:trading_app/feed/quote.dart';
import 'package:trading_app/feed/stock_catalog.dart';

class _ControllablePriceRepository implements PriceRepository {
  _ControllablePriceRepository(Quote initialQuote)
      : _quoteNotifier = ValueNotifier<Quote>(initialQuote);

  final ValueNotifier<Quote> _quoteNotifier;
  final ValueNotifier<FeedConfig> _configNotifier =
      ValueNotifier<FeedConfig>(const FeedConfig());

  void setQuote(Quote quote) {
    _quoteNotifier.value = quote;
  }

  @override
  List<StockInfo> get stocks => StockCatalog.stocks;

  @override
  ValueListenable<FeedConfig> get config => _configNotifier;

  @override
  Quote latest(String symbol) => _quoteNotifier.value;

  @override
  ValueListenable<Quote> quoteOf(String symbol) => _quoteNotifier;

  @override
  void pause() {}

  @override
  void resume() {}

  @override
  void setTicksPerSecondPerStock(int ticksPerSecondPerStock) {}

  @override
  void dispose() {
    _quoteNotifier.dispose();
    _configNotifier.dispose();
  }
}

class _DelayedOrFailingStorage implements VersionedJsonStorage {
  Completer<void>? pendingSave;
  bool shouldFail = false;
  Map<String, dynamic>? lastSavedData;

  @override
  T load<T>({
    required String key,
    required int expectedVersion,
    required T Function(Map<String, dynamic> data) fromJson,
    required T Function() fallback,
  }) {
    return fallback();
  }

  @override
  Future<void> save({
    required String key,
    required int version,
    required Map<String, dynamic> data,
  }) async {
    if (pendingSave != null) {
      await pendingSave!.future;
    }
    if (shouldFail) {
      throw const StorageWriteException('Write failed');
    }
    lastSavedData = data;
  }
}

void main() {
  final fixedNow = DateTime(2026, 12, 10, 14, 22, 8);

  group('TradeBloc', () {
    test('re-reads latest price at submit and rejects if ticked over balance', () async {
      final priceRepo = _ControllablePriceRepository(
        const Quote(
          symbol: 'RELIANCE',
          ltp: Money.fromRupees(2900),
          prevClose: Money.fromRupees(2900),
        ),
      );
      addTearDown(priceRepo.dispose);

      final storage = _DelayedOrFailingStorage();
      final portfolioRepo = PortfolioRepository(storage);
      addTearDown(portfolioRepo.dispose);
      // Set wallet to ₹29,200.00 so 10 * ₹2,900 = ₹29,000 is valid initially.
      await portfolioRepo.save(
        PortfolioState(wallet: const Wallet(balance: Money.fromRupees(29200))),
      );

      final bloc = TradeBloc(
        symbol: 'RELIANCE',
        priceRepository: priceRepo,
        portfolioRepository: portfolioRepo,
        initialQty: '10',
        clock: () => fixedNow,
      );
      addTearDown(bloc.close);

      expect(bloc.state.inlineError, isNull);

      // Price ticks up to ₹2,950 before user taps submit -> 10 * ₹2,950 = ₹29,500 > ₹29,200.
      priceRepo.setQuote(
        const Quote(
          symbol: 'RELIANCE',
          ltp: Money.fromRupees(2950),
          prevClose: Money.fromRupees(2900),
        ),
      );

      bloc.add(const TradeSubmitted());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.executedOrder, isNull);
      expect(bloc.state.inlineError, 'Insufficient balance');
      expect(portfolioRepo.currentState.orders, isEmpty);
      expect(portfolioRepo.currentState.wallet.balance, const Money.fromRupees(29200));
    });

    test('ignores double submit while first order save is in flight', () async {
      final priceRepo = _ControllablePriceRepository(
        const Quote(
          symbol: 'TCS',
          ltp: Money.fromRupees(4100),
          prevClose: Money.fromRupees(4100),
        ),
      );
      addTearDown(priceRepo.dispose);

      final storage = _DelayedOrFailingStorage();
      final portfolioRepo = PortfolioRepository(storage);
      addTearDown(portfolioRepo.dispose);

      final bloc = TradeBloc(
        symbol: 'TCS',
        priceRepository: priceRepo,
        portfolioRepository: portfolioRepo,
        initialQty: '2',
        clock: () => fixedNow,
      );
      addTearDown(bloc.close);

      storage.pendingSave = Completer<void>();

      bloc.add(const TradeSubmitted());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.isSubmitting, isTrue);

      // Second tap while submitting is ignored.
      bloc.add(const TradeSubmitted());
      await Future<void>.delayed(Duration.zero);

      storage.pendingSave!.complete();
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.isSubmitting, isFalse);
      expect(bloc.state.executedOrder, isNotNull);
      expect(portfolioRepo.currentState.orders.length, 1);
      expect(
        portfolioRepo.currentState.wallet.balance,
        const Money.fromRupees(991800),
      );
    });

    test('preserves portfolio state and shows submissionError when persist fails', () async {
      final priceRepo = _ControllablePriceRepository(
        const Quote(
          symbol: 'INFY',
          ltp: Money.fromRupees(1850),
          prevClose: Money.fromRupees(1850),
        ),
      );
      addTearDown(priceRepo.dispose);

      final storage = _DelayedOrFailingStorage()..shouldFail = true;
      final portfolioRepo = PortfolioRepository(storage);
      addTearDown(portfolioRepo.dispose);

      final bloc = TradeBloc(
        symbol: 'INFY',
        priceRepository: priceRepo,
        portfolioRepository: portfolioRepo,
        initialQty: '5',
        clock: () => fixedNow,
      );
      addTearDown(bloc.close);

      bloc.add(const TradeSubmitted());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.isSubmitting, isFalse);
      expect(bloc.state.executedOrder, isNull);
      expect(bloc.state.submissionError, isNotNull);
      expect(portfolioRepo.currentState.orders, isEmpty);
      expect(portfolioRepo.currentState.wallet.balance, Wallet.initialBalance);
    });

    test('increments/decrements quantity and persists order on success', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final portfolioRepo = PortfolioRepository(SharedPreferencesJsonStorage(prefs));
      addTearDown(portfolioRepo.dispose);

      final priceRepo = _ControllablePriceRepository(
        const Quote(
          symbol: 'ITC',
          ltp: Money.fromRupees(465),
          prevClose: Money.fromRupees(465),
        ),
      );
      addTearDown(priceRepo.dispose);

      final bloc = TradeBloc(
        symbol: 'ITC',
        priceRepository: priceRepo,
        portfolioRepository: portfolioRepo,
        clock: () => fixedNow,
      );
      addTearDown(bloc.close);

      bloc.add(const TradeIncrementRequested());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.rawQty, '2');

      bloc.add(const TradeDecrementRequested());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.rawQty, '1');

      bloc.add(const TradeSubmitted());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.executedOrder, isNotNull);
      expect(bloc.state.executedOrder!.qty, 1);
      expect(bloc.state.updatedBalance, const Money.fromRupees(999535));
    });
  });
}
