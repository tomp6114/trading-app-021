import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/storage/versioned_json_storage.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/watchlists_state.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_screen.dart';
import 'package:trading_app/feed/mock_feed.dart';
import 'package:trading_app/feed/price_repository.dart';

void main() {
  Future<(MockFeed, WatchlistRepository)> createDeps([
    WatchlistsState? initial,
  ]) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final priceRepo = MockFeed(random: Random(1));
    final watchlistRepo = WatchlistRepository(SharedPreferencesJsonStorage(prefs))
      ..load();
    if (initial != null) {
      await watchlistRepo.save(initial);
    }
    return (priceRepo, watchlistRepo);
  }

  Widget wrapWatchlist({
    required PriceRepository priceRepo,
    required WatchlistRepository watchlistRepo,
    ValueChanged<String>? onSelectStock,
    MediaQueryData? mediaQuery,
  }) {
    Widget child = MultiRepositoryProvider(
      providers: [
        RepositoryProvider<PriceRepository>.value(value: priceRepo),
        RepositoryProvider<WatchlistRepository>.value(value: watchlistRepo),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: WatchlistScreen(onSelectStock: onSelectStock),
      ),
    );
    if (mediaQuery != null) {
      child = MediaQuery(data: mediaQuery, child: child);
    }
    return child;
  }

  group('WatchlistScreen', () {
    testWidgets('shows empty state and adds/removes stocks via picker sheet', (
      tester,
    ) async {
      final (priceRepo, watchlistRepo) = await createDeps();
      addTearDown(priceRepo.dispose);

      String? selectedSymbol;
      await tester.pumpWidget(
        wrapWatchlist(
          priceRepo: priceRepo,
          watchlistRepo: watchlistRepo,
          onSelectStock: (s) => selectedSymbol = s,
        ),
      );

      expect(find.text('No stocks in this watchlist'), findsOneWidget);
      expect(find.text('0 / 10'), findsOneWidget);

      await tester.tap(find.text('Add stocks'));
      await tester.pumpAndSettle();

      expect(find.text('Watchlist 1 · 0 selected'), findsOneWidget);

      // Search filters to RELIANCE and adds it.
      await tester.enterText(find.byType(TextField), 'REL');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('picker-RELIANCE')));
      await tester.pump();
      expect(find.text('Watchlist 1 · 1 selected'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(find.text('1 / 10'), findsOneWidget);
      expect(find.text('RELIANCE'), findsOneWidget);

      // Tapping row opens ticket callback with symbol.
      await tester.tap(find.text('RELIANCE'));
      expect(selectedSymbol, 'RELIANCE');
    });

    testWidgets('creates, renames, and deletes watchlists with confirmation', (
      tester,
    ) async {
      final (priceRepo, watchlistRepo) = await createDeps();
      addTearDown(priceRepo.dispose);

      await tester.pumpWidget(
        wrapWatchlist(priceRepo: priceRepo, watchlistRepo: watchlistRepo),
      );

      // Create new watchlist.
      await tester.tap(find.bySemanticsLabel('Create new watchlist'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Nifty Core');
      await tester.pump();
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      expect(find.text('Nifty Core'), findsOneWidget);

      // Rename via popup menu.
      await tester.tap(find.byTooltip('Watchlist actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename watchlist'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Banking');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Banking'), findsOneWidget);

      // Delete with confirmation dialog.
      await tester.tap(find.byTooltip('Watchlist actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete watchlist'));
      await tester.pumpAndSettle();
      expect(find.text('Delete "Banking"?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Banking'), findsNothing);
      expect(find.text('Watchlist 1'), findsOneWidget);
    });

    testWidgets('supports swipe to remove and large text scale without overflow', (
      tester,
    ) async {
      final (priceRepo, watchlistRepo) = await createDeps(
        WatchlistsState(
          lists: [
            Watchlist(
              id: 'wl-1',
              name: 'Watchlist 1',
              symbols: const ['RELIANCE', 'TCS'],
            ),
          ],
          activeListId: 'wl-1',
        ),
      );
      addTearDown(priceRepo.dispose);

      await tester.pumpWidget(
        wrapWatchlist(
          priceRepo: priceRepo,
          watchlistRepo: watchlistRepo,
          mediaQuery: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(2.0),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.drag(find.byKey(const ValueKey('RELIANCE')), const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(find.text('RELIANCE'), findsNothing);
      expect(find.text('TCS'), findsOneWidget);
      expect(watchlistRepo.currentState.activeList.symbols, ['TCS']);
    });

    testWidgets('reordering watchlist rows preserves symbol price identity', (
      tester,
    ) async {
      final (priceRepo, watchlistRepo) = await createDeps(
        WatchlistsState(
          lists: [
            Watchlist(
              id: 'wl-1',
              name: 'Watchlist 1',
              symbols: const ['RELIANCE', 'TCS'],
            ),
          ],
          activeListId: 'wl-1',
        ),
      );
      addTearDown(priceRepo.dispose);

      await tester.pumpWidget(
        wrapWatchlist(priceRepo: priceRepo, watchlistRepo: watchlistRepo),
      );

      final list = tester.widget<ReorderableListView>(
        find.byType(ReorderableListView),
      );
      list.onReorder(0, 2);
      await tester.pumpAndSettle();

      expect(watchlistRepo.currentState.activeList.symbols, ['TCS', 'RELIANCE']);
      final tcsY = tester.getTopLeft(find.byKey(const ValueKey('TCS'))).dy;
      final relianceY =
          tester.getTopLeft(find.byKey(const ValueKey('RELIANCE'))).dy;
      expect(tcsY, lessThan(relianceY));
      expect(find.text('₹4,100.00'), findsOneWidget);
      expect(find.text('₹2,950.00'), findsOneWidget);
    });
  });
}
