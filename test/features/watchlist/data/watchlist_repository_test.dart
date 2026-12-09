import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/storage/versioned_json_storage.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/watchlists_state.dart';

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
    throw const StorageWriteException('Write failed');
  }
}

void main() {
  group('WatchlistRepository', () {
    test('falls back to one empty watchlist when missing or corrupt', () async {
      SharedPreferences.setMockInitialValues({
        WatchlistRepository.storageKey: '{corrupt',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = WatchlistRepository(SharedPreferencesJsonStorage(prefs));

      final loaded = repo.load();
      expect(loaded.lists.length, 1);
      expect(loaded.activeList.name, 'Watchlist 1');
      expect(loaded.activeList.symbols, isEmpty);
    });

    test('persists and restores watchlists_v1 across repository instances', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo1 = WatchlistRepository(SharedPreferencesJsonStorage(prefs));

      final next = WatchlistsState(
        lists: [
          Watchlist(
            id: 'wl-1',
            name: 'Watchlist 1',
            symbols: const ['RELIANCE', 'TCS'],
          ),
          Watchlist(
            id: 'wl-2',
            name: 'Banking',
            symbols: const ['HDFCBANK'],
          ),
        ],
        activeListId: 'wl-2',
      );
      await repo1.save(next);

      final repo2 = WatchlistRepository(SharedPreferencesJsonStorage(prefs));
      expect(repo2.load(), next);
    });

    test('preserves currentState when storage write throws', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = WatchlistRepository(
        _FailingWriteStorage(SharedPreferencesJsonStorage(prefs)),
      );
      final initial = repo.load();

      await expectLater(
        repo.save(
          initial.copyWith(
            lists: [
              initial.activeList.copyWith(symbols: const ['RELIANCE']),
            ],
          ),
        ),
        throwsA(isA<StorageWriteException>()),
      );
      expect(repo.currentState, initial);
    });
  });
}
