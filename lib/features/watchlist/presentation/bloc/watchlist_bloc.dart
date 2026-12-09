import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/watchlist_name_validator.dart';
import 'package:trading_app/features/watchlist/domain/watchlists_state.dart';
import 'package:trading_app/feed/stock_catalog.dart';

part 'watchlist_event.dart';
part 'watchlist_state.dart';

/// Manages multi-list watchlists, stock membership, reordering, and persistence.
class WatchlistBloc extends Bloc<WatchlistEvent, WatchlistState> {
  WatchlistBloc({required WatchlistRepository repository})
      : _repository = repository,
        super(WatchlistState(watchlists: repository.currentState)) {
    on<WatchlistSelected>(_onSelected);
    on<WatchlistCreated>(_onCreated);
    on<WatchlistRenamed>(_onRenamed);
    on<WatchlistDeleted>(_onDeleted);
    on<WatchlistStockToggled>(_onStockToggled);
    on<WatchlistStockRemoved>(_onStockRemoved);
    on<WatchlistReordered>(_onReordered);
  }

  final WatchlistRepository _repository;

  Future<void> _onSelected(
    WatchlistSelected event,
    Emitter<WatchlistState> emit,
  ) async {
    if (!state.lists.any((l) => l.id == event.listId) ||
        state.watchlists.activeListId == event.listId) {
      return;
    }
    final next = state.watchlists.copyWith(activeListId: event.listId);
    await _persistAndEmit(next, emit);
  }

  Future<void> _onCreated(
    WatchlistCreated event,
    Emitter<WatchlistState> emit,
  ) async {
    final validationError = WatchlistNameValidator.validate(
      rawName: event.name,
      existingLists: state.lists,
    );
    if (validationError != null) {
      emit(state.copyWith(errorMessage: validationError));
      return;
    }

    final trimmed = event.name.trim();
    final newId = _nextListId();
    final newList = Watchlist(id: newId, name: trimmed);
    final next = state.watchlists.copyWith(
      lists: [...state.lists, newList],
      activeListId: newId,
    );
    await _persistAndEmit(next, emit);
  }

  Future<void> _onRenamed(
    WatchlistRenamed event,
    Emitter<WatchlistState> emit,
  ) async {
    final validationError = WatchlistNameValidator.validate(
      rawName: event.newName,
      existingLists: state.lists,
      editingListId: event.listId,
    );
    if (validationError != null) {
      emit(state.copyWith(errorMessage: validationError));
      return;
    }

    final trimmed = event.newName.trim();
    final updatedLists = [
      for (final list in state.lists)
        if (list.id == event.listId) list.copyWith(name: trimmed) else list,
    ];
    final next = state.watchlists.copyWith(lists: updatedLists);
    await _persistAndEmit(next, emit);
  }

  Future<void> _onDeleted(
    WatchlistDeleted event,
    Emitter<WatchlistState> emit,
  ) async {
    if (state.lists.length <= 1) {
      return;
    }
    final remaining = [
      for (final list in state.lists)
        if (list.id != event.listId) list,
    ];
    if (remaining.length == state.lists.length) {
      return;
    }
    final nextActiveId = state.watchlists.activeListId == event.listId
        ? remaining.first.id
        : state.watchlists.activeListId;
    final next = state.watchlists.copyWith(
      lists: remaining,
      activeListId: nextActiveId,
    );
    await _persistAndEmit(next, emit);
  }

  Future<void> _onStockToggled(
    WatchlistStockToggled event,
    Emitter<WatchlistState> emit,
  ) async {
    if (StockCatalog.bySymbol(event.symbol) == null) {
      return;
    }
    final active = state.activeList;
    final updatedSymbols = active.contains(event.symbol)
        ? [for (final s in active.symbols) if (s != event.symbol) s]
        : [...active.symbols, event.symbol];
    await _updateActiveSymbols(updatedSymbols, emit);
  }

  Future<void> _onStockRemoved(
    WatchlistStockRemoved event,
    Emitter<WatchlistState> emit,
  ) async {
    final active = state.activeList;
    if (!active.contains(event.symbol)) {
      return;
    }
    final updatedSymbols = [
      for (final s in active.symbols)
        if (s != event.symbol) s,
    ];
    await _updateActiveSymbols(updatedSymbols, emit);
  }

  Future<void> _onReordered(
    WatchlistReordered event,
    Emitter<WatchlistState> emit,
  ) async {
    final symbols = List<String>.of(state.activeList.symbols);
    if (event.oldIndex < 0 ||
        event.oldIndex >= symbols.length ||
        event.newIndex < 0 ||
        event.newIndex > symbols.length) {
      return;
    }
    final targetIndex =
        event.oldIndex < event.newIndex ? event.newIndex - 1 : event.newIndex;
    if (targetIndex == event.oldIndex) {
      return;
    }
    final moved = symbols.removeAt(event.oldIndex);
    symbols.insert(targetIndex, moved);
    await _updateActiveSymbols(symbols, emit);
  }

  Future<void> _updateActiveSymbols(
    List<String> symbols,
    Emitter<WatchlistState> emit,
  ) async {
    final activeId = state.activeList.id;
    final updatedLists = [
      for (final list in state.lists)
        if (list.id == activeId) list.copyWith(symbols: symbols) else list,
    ];
    final next = state.watchlists.copyWith(lists: updatedLists);
    await _persistAndEmit(next, emit);
  }

  Future<void> _persistAndEmit(
    WatchlistsState next,
    Emitter<WatchlistState> emit,
  ) async {
    try {
      await _repository.save(next);
      emit(WatchlistState(watchlists: next));
    } catch (_) {
      emit(
        state.copyWith(
          errorMessage: 'Unable to save watchlists. Please try again.',
        ),
      );
    }
  }

  String _nextListId() {
    var counter = state.lists.length + 1;
    while (state.lists.any((l) => l.id == 'wl-$counter')) {
      counter++;
    }
    return 'wl-$counter';
  }
}
