import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/versioned_json_storage.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/order_executor.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_state.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';
import 'package:trading_app/feed/quote.dart';

class _FailingWriteStorage implements VersionedJsonStorage {
  _FailingWriteStorage(this._delegate);

  final VersionedJsonStorage _delegate;

  @override
  T load<T>({
    required String key,
    required int expectedVersion,
    required T Function(Map<String, dynamic> data) fromJson,
    required T Function() fallback,
  }) {
    return _delegate.load(
      key: key,
      expectedVersion: expectedVersion,
      fromJson: fromJson,
      fallback: fallback,
    );
  }

  @override
  Future<void> save({
    required String key,
    required int version,
    required Map<String, dynamic> data,
  }) async {
    throw const StorageWriteException('Disk full');
  }
}

void main() {
  group('PortfolioRepository', () {
    test('loads default initial state when storage is empty or corrupt', () async {
      SharedPreferences.setMockInitialValues({
        PortfolioRepository.storageKey: '{corrupt-json',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = PortfolioRepository(SharedPreferencesJsonStorage(prefs));
      addTearDown(repo.dispose);

      final state = repo.load();
      expect(state.wallet.balance, Wallet.initialBalance);
      expect(state.holdings, isEmpty);
      expect(state.orders, isEmpty);
    });

    test('saves and restores wallet, holdings, and orders in one portfolio_v1 key', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo1 = PortfolioRepository(SharedPreferencesJsonStorage(prefs));

      final execution = OrderExecutor.execute(
        repo1.load(),
        const OrderRequest(symbol: 'RELIANCE', side: OrderSide.buy, qty: 10),
        const Quote(
          symbol: 'RELIANCE',
          ltp: Money.fromRupees(2950),
          prevClose: Money.fromRupees(2950),
        ),
        DateTime(2026, 12, 10, 11, 0),
      ) as OrderSuccess;

      final streamed = <PortfolioState>[];
      final sub = repo1.stateStream.listen(streamed.add);

      await repo1.save(execution.nextState);
      await Future<void>.delayed(Duration.zero);

      expect(repo1.currentState, execution.nextState);
      expect(streamed, [execution.nextState]);
      expect(prefs.getKeys(), {PortfolioRepository.storageKey});

      await sub.cancel();
      repo1.dispose();

      // Reload in a fresh repository instance to simulate app restart.
      final repo2 = PortfolioRepository(SharedPreferencesJsonStorage(prefs));
      addTearDown(repo2.dispose);
      final restored = repo2.load();
      expect(restored, execution.nextState);
    });

    test('does not mutate currentState or emit when storage write fails', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final failingStorage = _FailingWriteStorage(SharedPreferencesJsonStorage(prefs));
      final repo = PortfolioRepository(failingStorage);
      addTearDown(repo.dispose);

      final initial = repo.load();
      final streamed = <PortfolioState>[];
      final sub = repo.stateStream.listen(streamed.add);

      final execution = OrderExecutor.execute(
        initial,
        const OrderRequest(symbol: 'TCS', side: OrderSide.buy, qty: 1),
        const Quote(
          symbol: 'TCS',
          ltp: Money.fromRupees(4100),
          prevClose: Money.fromRupees(4100),
        ),
        DateTime(2026, 12, 10, 11, 5),
      ) as OrderSuccess;

      await expectLater(
        repo.save(execution.nextState),
        throwsA(isA<StorageWriteException>()),
      );
      await Future<void>.delayed(Duration.zero);

      expect(repo.currentState, initial);
      expect(streamed, isEmpty);
      await sub.cancel();
    });
  });
}
