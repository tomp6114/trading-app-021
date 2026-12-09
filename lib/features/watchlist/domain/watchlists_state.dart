import 'package:equatable/equatable.dart';

import 'watchlist.dart';

/// Immutable collection of user watchlists and the currently selected list ID.
class WatchlistsState extends Equatable {
  /// Creates a [WatchlistsState] containing at least one [Watchlist].
  WatchlistsState({
    required List<Watchlist> lists,
    required this.activeListId,
  })  : assert(lists.isNotEmpty),
        lists = List.unmodifiable(lists);

  /// Default state with one empty watchlist.
  factory WatchlistsState.initial() {
    final defaultList = Watchlist(id: 'wl-1', name: 'Watchlist 1');
    return WatchlistsState(
      lists: [defaultList],
      activeListId: defaultList.id,
    );
  }

  final List<Watchlist> lists;
  final String activeListId;

  /// Currently selected watchlist, falling back to the first list if ID is absent.
  Watchlist get activeList => lists.firstWhere(
        (list) => list.id == activeListId,
        orElse: () => lists.first,
      );

  WatchlistsState copyWith({
    List<Watchlist>? lists,
    String? activeListId,
  }) {
    return WatchlistsState(
      lists: lists ?? this.lists,
      activeListId: activeListId ?? this.activeListId,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'activeListId': activeListId,
        'lists': [for (final list in lists) list.toJson()],
      };

  /// Deserializes [WatchlistsState], throwing [FormatException] on invalid payloads.
  factory WatchlistsState.fromJson(Map<String, dynamic> json) {
    final activeId = json['activeListId'];
    final rawLists = json['lists'];
    if (activeId is! String || rawLists is! List || rawLists.isEmpty) {
      throw const FormatException('Invalid watchlists payload');
    }

    final lists = <Watchlist>[];
    final seenNames = <String>{};
    final seenIds = <String>{};
    for (final entry in rawLists) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Invalid watchlist entry');
      }
      final list = Watchlist.fromJson(entry);
      final normalizedName = list.name.toLowerCase();
      if (!seenIds.add(list.id) || !seenNames.add(normalizedName)) {
        throw const FormatException('Duplicate watchlist id or name');
      }
      lists.add(list);
    }

    final resolvedActiveId = lists.any((l) => l.id == activeId)
        ? activeId
        : lists.first.id;

    return WatchlistsState(
      lists: lists,
      activeListId: resolvedActiveId,
    );
  }

  @override
  List<Object?> get props => [lists, activeListId];
}
