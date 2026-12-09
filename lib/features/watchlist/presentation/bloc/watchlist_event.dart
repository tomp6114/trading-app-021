part of 'watchlist_bloc.dart';

/// Base event for [WatchlistBloc].
sealed class WatchlistEvent extends Equatable {
  const WatchlistEvent();

  @override
  List<Object?> get props => const [];
}

/// Switches the active watchlist tab/chip.
final class WatchlistSelected extends WatchlistEvent {
  const WatchlistSelected(this.listId);

  final String listId;

  @override
  List<Object?> get props => [listId];
}

/// Creates a new watchlist with trimmed [name] and selects it.
final class WatchlistCreated extends WatchlistEvent {
  const WatchlistCreated(this.name);

  final String name;

  @override
  List<Object?> get props => [name];
}

/// Renames an existing watchlist identified by [listId].
final class WatchlistRenamed extends WatchlistEvent {
  const WatchlistRenamed({
    required this.listId,
    required this.newName,
  });

  final String listId;
  final String newName;

  @override
  List<Object?> get props => [listId, newName];
}

/// Deletes an existing watchlist identified by [listId] (when more than one exists).
final class WatchlistDeleted extends WatchlistEvent {
  const WatchlistDeleted(this.listId);

  final String listId;

  @override
  List<Object?> get props => [listId];
}

/// Adds [symbol] to the active watchlist if absent, or removes it if present.
final class WatchlistStockToggled extends WatchlistEvent {
  const WatchlistStockToggled(this.symbol);

  final String symbol;

  @override
  List<Object?> get props => [symbol];
}

/// Removes [symbol] from the active watchlist.
final class WatchlistStockRemoved extends WatchlistEvent {
  const WatchlistStockRemoved(this.symbol);

  final String symbol;

  @override
  List<Object?> get props => [symbol];
}

/// Reorders a symbol within the active watchlist using ReorderableListView indices.
final class WatchlistReordered extends WatchlistEvent {
  const WatchlistReordered({
    required this.oldIndex,
    required this.newIndex,
  });

  final int oldIndex;
  final int newIndex;

  @override
  List<Object?> get props => [oldIndex, newIndex];
}
