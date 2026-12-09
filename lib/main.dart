import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/core/storage/versioned_json_storage.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';
import 'package:trading_app/feed/mock_feed.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final storage = SharedPreferencesJsonStorage(preferences);
  final portfolioRepository = PortfolioRepository(storage)..load();
  final watchlistRepository = WatchlistRepository(storage)..load();
  final feed = MockFeed()..start();

  runApp(
    TradingApp(
      priceRepository: feed,
      portfolioRepository: portfolioRepository,
      watchlistRepository: watchlistRepository,
    ),
  );
}
