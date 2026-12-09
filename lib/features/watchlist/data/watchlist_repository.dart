import 'package:trading_app/core/storage/versioned_json_storage.dart';
import 'package:trading_app/features/watchlist/domain/watchlists_state.dart';

/// Persists and loads user watchlists under the versioned `watchlists_v1` key.
class WatchlistRepository {
  /// Creates a [WatchlistRepository] backed by [storage].
  WatchlistRepository(this._storage);

  /// `SharedPreferences` key storing all watchlists and active selection.
  static const String storageKey = 'watchlists_v1';

  /// Current schema version for [storageKey].
  static const int schemaVersion = 1;

  final VersionedJsonStorage _storage;
  WatchlistsState _state = WatchlistsState.initial();

  /// Latest loaded or persisted [WatchlistsState].
  WatchlistsState get currentState => _state;

  /// Loads `watchlists_v1`, falling back to one empty watchlist on missing or corrupt data.
  WatchlistsState load() {
    _state = _storage.load<WatchlistsState>(
      key: storageKey,
      expectedVersion: schemaVersion,
      fromJson: WatchlistsState.fromJson,
      fallback: WatchlistsState.initial,
    );
    return _state;
  }

  /// Persists [nextState] before updating [currentState].
  Future<void> save(WatchlistsState nextState) async {
    await _storage.save(
      key: storageKey,
      version: schemaVersion,
      data: nextState.toJson(),
    );
    _state = nextState;
  }
}
