import 'dart:async';

import 'package:trading_app/core/storage/versioned_json_storage.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_state.dart';

/// Persists and broadcasts the single versioned `portfolio_v1` state snapshot.
class PortfolioRepository {
  /// Creates a [PortfolioRepository] backed by [storage].
  PortfolioRepository(this._storage);

  /// `SharedPreferences` key storing wallet, holdings, and orders in one JSON payload.
  static const String storageKey = 'portfolio_v1';

  /// Current schema version for [storageKey].
  static const int schemaVersion = 1;

  final VersionedJsonStorage _storage;
  final StreamController<PortfolioState> _controller =
      StreamController<PortfolioState>.broadcast();

  PortfolioState _state = PortfolioState.initial();
  bool _disposed = false;

  /// Latest loaded or saved [PortfolioState].
  PortfolioState get currentState => _state;

  /// Broadcast stream emitting whenever [currentState] is loaded or saved.
  Stream<PortfolioState> get stateStream => _controller.stream;

  /// Loads `portfolio_v1`, falling back to a fresh initial portfolio if missing or corrupt.
  PortfolioState load() {
    final loaded = _storage.load<PortfolioState>(
      key: storageKey,
      expectedVersion: schemaVersion,
      fromJson: PortfolioState.fromJson,
      fallback: PortfolioState.initial,
    );
    _state = loaded;
    if (!_disposed) {
      _controller.add(loaded);
    }
    return loaded;
  }

  /// Atomically persists [nextState] before updating [currentState] or notifying listeners.
  Future<void> save(PortfolioState nextState) async {
    await _storage.save(
      key: storageKey,
      version: schemaVersion,
      data: nextState.toJson(),
    );
    _state = nextState;
    if (!_disposed) {
      _controller.add(nextState);
    }
  }

  /// Releases the broadcast stream controller.
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _controller.close();
  }
}
