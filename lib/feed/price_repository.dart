import 'package:flutter/foundation.dart';
import 'feed_config.dart';
import 'quote.dart';
import 'stock_catalog.dart';

/// Read-only market data contract exposing per-symbol listenables and synchronous quotes.
abstract interface class PriceRepository {
  /// Ordered catalog of supported NSE equities.
  List<StockInfo> get stocks;

  /// Per-symbol quote listenable so widgets rebuild only when their symbol updates.
  ValueListenable<Quote> quoteOf(String symbol);

  /// Synchronous snapshot of the latest committed quote for [symbol].
  Quote latest(String symbol);

  /// Observable feed rate and pause configuration.
  ValueListenable<FeedConfig> get config;

  /// Updates the per-stock tick generation rate.
  void setTicksPerSecondPerStock(int ticksPerSecondPerStock);

  /// Pauses tick generation while retaining the latest prices.
  void pause();

  /// Resumes tick generation from the latest prices.
  void resume();

  /// Releases timers and quote notifiers.
  void dispose();
}
