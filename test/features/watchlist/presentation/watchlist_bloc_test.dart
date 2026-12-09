import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/storage/versioned_json_storage.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';

void main() {
  Future<(WatchlistRepository, WatchlistBloc)> createBloc() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = WatchlistRepository(SharedPreferencesJsonStorage(prefs))..load();
    final bloc = WatchlistBloc(repository: repo);
    return (repo, bloc);
  }

  group('WatchlistBloc', () {
    test('creates, selects, renames, and deletes watchlists with validation', () async {
      final (repo, bloc) = await createBloc();
      addTearDown(bloc.close);

      expect(bloc.state.lists.length, 1);
      expect(bloc.state.activeList.name, 'Watchlist 1');

      // Create valid list
      bloc.add(const WatchlistCreated('  Nifty 50  '));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.lists.length, 2);
      expect(bloc.state.activeList.name, 'Nifty 50');

      // Reject case-insensitive duplicate name
      bloc.add(const WatchlistCreated('nifty 50'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.lists.length, 2);
      expect(bloc.state.errorMessage, 'Watchlist name already exists');

      // Rename active list
      final secondId = bloc.state.activeList.id;
      bloc.add(WatchlistRenamed(listId: secondId, newName: 'Banking'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.activeList.name, 'Banking');
      expect(bloc.state.errorMessage, isNull);

      // Delete active list -> switches back to first list
      bloc.add(WatchlistDeleted(secondId));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.lists.length, 1);
      expect(bloc.state.activeList.name, 'Watchlist 1');

      // Cannot delete the last remaining list
      bloc.add(WatchlistDeleted(bloc.state.activeList.id));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.lists.length, 1);
      expect(repo.currentState.lists.length, 1);
    });

    test('toggles, reorders, and removes symbols without duplicates', () async {
      final (repo, bloc) = await createBloc();
      addTearDown(bloc.close);

      bloc.add(const WatchlistStockToggled('RELIANCE'));
      bloc.add(const WatchlistStockToggled('TCS'));
      bloc.add(const WatchlistStockToggled('INFY'));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.activeList.symbols, ['RELIANCE', 'TCS', 'INFY']);

      // Reorder index 0 (RELIANCE) down past index 2 -> ReorderableListView passes newIndex=3
      bloc.add(const WatchlistReordered(oldIndex: 0, newIndex: 3));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.activeList.symbols, ['TCS', 'INFY', 'RELIANCE']);

      // Reorder index 2 (RELIANCE) up to 0
      bloc.add(const WatchlistReordered(oldIndex: 2, newIndex: 0));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.activeList.symbols, ['RELIANCE', 'TCS', 'INFY']);

      // Toggle off TCS, remove INFY
      bloc.add(const WatchlistStockToggled('TCS'));
      bloc.add(const WatchlistStockRemoved('INFY'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.activeList.symbols, ['RELIANCE']);
      expect(repo.currentState.activeList.symbols, ['RELIANCE']);
    });
  });
}
