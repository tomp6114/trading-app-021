part of 'watchlist_bloc.dart';

/// Immutable UI state exposed by [WatchlistBloc].
class WatchlistState extends Equatable {
  const WatchlistState({
    required this.watchlists,
    this.errorMessage,
  });

  final WatchlistsState watchlists;
  final String? errorMessage;

  List<Watchlist> get lists => watchlists.lists;
  Watchlist get activeList => watchlists.activeList;

  WatchlistState copyWith({
    WatchlistsState? watchlists,
    String? errorMessage,
    bool clearError = false,
  }) {
    return WatchlistState(
      watchlists: watchlists ?? this.watchlists,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [watchlists, errorMessage];
}
