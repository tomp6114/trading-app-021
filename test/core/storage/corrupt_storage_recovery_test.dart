import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/storage/versioned_json_storage.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';

void main() {
  group('Corrupt storage recovery', () {
    final corruptPortfolioPayloads = <String, String>{
      'malformed json': '{broken',
      'wrong version': '{"version":2,"data":{"wallet":{"balancePaise":100},"holdings":[],"orders":[]}}',
      'float balance': '{"version":1,"data":{"wallet":{"balancePaise":1000.5},"holdings":[],"orders":[]}}',
      'negative balance': '{"version":1,"data":{"wallet":{"balancePaise":-1},"holdings":[],"orders":[]}}',
      'zero holding qty': '{"version":1,"data":{"wallet":{"balancePaise":100},"holdings":[{"symbol":"TCS","qty":0,"investedPaise":100}],"orders":[]}}',
      'invalid order side': '{"version":1,"data":{"wallet":{"balancePaise":100},"holdings":[],"orders":[{"id":"1","symbol":"TCS","side":"short","qty":1,"pricePaise":100,"executedAtMs":1}]}}',
    };

    for (final entry in corruptPortfolioPayloads.entries) {
      test('PortfolioRepository recovers safely from ${entry.key}', () async {
        SharedPreferences.setMockInitialValues({
          PortfolioRepository.storageKey: entry.value,
        });
        final prefs = await SharedPreferences.getInstance();
        final repo = PortfolioRepository(SharedPreferencesJsonStorage(prefs));
        addTearDown(repo.dispose);

        final state = repo.load();
        expect(state.wallet.balance, Wallet.initialBalance);
        expect(state.holdings, isEmpty);
        expect(state.orders, isEmpty);
      });
    }

    final corruptWatchlistPayloads = <String, String>{
      'malformed json': 'not-json',
      'empty lists': '{"version":1,"data":{"activeListId":"wl-1","lists":[]}}',
      'duplicate names': '{"version":1,"data":{"activeListId":"wl-1","lists":[{"id":"wl-1","name":"Core","symbols":[]},{"id":"wl-2","name":"core","symbols":[]}]}}',
      'too long name': '{"version":1,"data":{"activeListId":"wl-1","lists":[{"id":"wl-1","name":"${"X" * 30}","symbols":[]}]}}',
    };

    for (final entry in corruptWatchlistPayloads.entries) {
      test('WatchlistRepository recovers safely from ${entry.key}', () async {
        SharedPreferences.setMockInitialValues({
          WatchlistRepository.storageKey: entry.value,
        });
        final prefs = await SharedPreferences.getInstance();
        final repo = WatchlistRepository(SharedPreferencesJsonStorage(prefs));

        final state = repo.load();
        expect(state.lists.length, 1);
        expect(state.activeList.name, 'Watchlist 1');
        expect(state.activeList.symbols, isEmpty);
      });
    }

    test('WatchlistRepository strips unknown and duplicate symbols from valid lists', () async {
      SharedPreferences.setMockInitialValues({
        WatchlistRepository.storageKey:
            '{"version":1,"data":{"activeListId":"wl-1","lists":[{"id":"wl-1","name":"Core","symbols":["RELIANCE","FAKE","RELIANCE","TCS"]}]}}',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = WatchlistRepository(SharedPreferencesJsonStorage(prefs));

      final state = repo.load();
      expect(state.activeList.symbols, ['RELIANCE', 'TCS']);
    });
  });
}
