import 'package:flutter/material.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/feed/mock_feed.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final feed = MockFeed()..start();
  runApp(TradingApp(priceRepository: feed));
}
