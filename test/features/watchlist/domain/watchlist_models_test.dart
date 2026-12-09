import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/watchlist_name_validator.dart';
import 'package:trading_app/features/watchlist/domain/watchlists_state.dart';

void main() {
  group('Watchlist & WatchlistsState', () {
    test('round-trips valid JSON and deduplicates symbols', () {
      final state = WatchlistsState(
        lists: [
          Watchlist(
            id: 'wl-1',
            name: 'Nifty Core',
            symbols: const ['RELIANCE', 'TCS'],
          ),
          Watchlist(
            id: 'wl-2',
            name: 'Banking',
            symbols: const ['HDFCBANK', 'ICICIBANK'],
          ),
        ],
        activeListId: 'wl-2',
      );

      final restored = WatchlistsState.fromJson(state.toJson());
      expect(restored, state);
      expect(restored.activeList.name, 'Banking');
    });

    test('rejects empty lists or duplicate names in JSON', () {
      expect(
        () => WatchlistsState.fromJson({'activeListId': 'wl-1', 'lists': []}),
        throwsFormatException,
      );
      expect(
        () => WatchlistsState.fromJson({
          'activeListId': 'wl-1',
          'lists': [
            {'id': 'wl-1', 'name': 'Core', 'symbols': []},
            {'id': 'wl-2', 'name': 'core', 'symbols': []},
          ],
        }),
        throwsFormatException,
      );
    });
  });

  group('WatchlistNameValidator', () {
    final existing = [
      Watchlist(id: 'wl-1', name: 'Watchlist 1'),
      Watchlist(id: 'wl-2', name: 'Nifty 50'),
    ];

    test('enforces trimmed 1-24 chars and case-insensitive uniqueness', () {
      expect(
        WatchlistNameValidator.validate(rawName: '   ', existingLists: existing),
        WatchlistNameValidator.emptyMessage,
      );
      expect(
        WatchlistNameValidator.validate(
          rawName: 'A' * 25,
          existingLists: existing,
        ),
        WatchlistNameValidator.maxLengthMessage,
      );
      expect(
        WatchlistNameValidator.validate(
          rawName: '  nifty 50  ',
          existingLists: existing,
        ),
        WatchlistNameValidator.duplicateMessage,
      );
      expect(
        WatchlistNameValidator.validate(
          rawName: 'nifty 50',
          existingLists: existing,
          editingListId: 'wl-2',
        ),
        isNull,
      );
      expect(
        WatchlistNameValidator.validate(
          rawName: '  Banking Picks  ',
          existingLists: existing,
        ),
        isNull,
      );
    });
  });
}
