import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app/app/router.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/storage/versioned_json_storage.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';
import 'package:trading_app/feed/mock_feed.dart';
import 'package:trading_app/feed/price_repository.dart';

/// Root application widget providing app-scoped repositories, lifecycle pause, theme, and router.
class TradingApp extends StatefulWidget {
  const TradingApp({
    this.priceRepository,
    this.portfolioRepository,
    this.watchlistRepository,
    this.router,
    super.key,
  });

  final PriceRepository? priceRepository;
  final PortfolioRepository? portfolioRepository;
  final WatchlistRepository? watchlistRepository;
  final GoRouter? router;

  @override
  State<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends State<TradingApp> {
  late final _InMemoryJsonStorage _fallbackStorage = _InMemoryJsonStorage();
  late final GoRouter _router = widget.router ?? createAppRouter();
  late final PriceRepository _priceRepository =
      widget.priceRepository ?? MockFeed();
  late final bool _ownsPriceRepository = widget.priceRepository == null;
  late final PortfolioRepository _portfolioRepository =
      widget.portfolioRepository ??
      (PortfolioRepository(_fallbackStorage)..load());
  late final bool _ownsPortfolioRepository = widget.portfolioRepository == null;
  late final WatchlistRepository _watchlistRepository =
      widget.watchlistRepository ??
      (WatchlistRepository(_fallbackStorage)..load());
  late final AppLifecycleListener _lifecycleListener;
  bool _pausedByLifecycle = false;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onPause: _onLifecyclePause,
      onHide: _onLifecyclePause,
      onResume: _onLifecycleResume,
    );
  }

  void _onLifecyclePause() {
    if (!_priceRepository.config.value.paused) {
      _pausedByLifecycle = true;
      _priceRepository.pause();
    }
  }

  void _onLifecycleResume() {
    if (_pausedByLifecycle) {
      _pausedByLifecycle = false;
      _priceRepository.resume();
    }
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    if (_ownsPriceRepository) {
      _priceRepository.dispose();
    }
    if (_ownsPortfolioRepository) {
      _portfolioRepository.dispose();
    }
    if (widget.router == null) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<PriceRepository>.value(value: _priceRepository),
        RepositoryProvider<PortfolioRepository>.value(
          value: _portfolioRepository,
        ),
        RepositoryProvider<WatchlistRepository>.value(
          value: _watchlistRepository,
        ),
      ],
      child: MaterialApp.router(
        title: '021 Trade',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        routerConfig: _router,
      ),
    );
  }
}

class _InMemoryJsonStorage implements VersionedJsonStorage {
  final Map<String, Map<String, dynamic>> _store = {};

  @override
  T load<T>({
    required String key,
    required int expectedVersion,
    required T Function(Map<String, dynamic> data) fromJson,
    required T Function() fallback,
  }) {
    final entry = _store[key];
    if (entry == null || entry['version'] != expectedVersion) {
      return fallback();
    }
    return fromJson(entry['data'] as Map<String, dynamic>);
  }

  @override
  Future<void> save({
    required String key,
    required int version,
    required Map<String, dynamic> data,
  }) async {
    _store[key] = {'version': version, 'data': data};
  }
}
