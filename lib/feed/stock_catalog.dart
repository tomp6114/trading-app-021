import 'package:flutter/foundation.dart';
import 'package:trading_app/core/money/money.dart';

/// Immutable metadata and previous close price for a supported NSE stock.
@immutable
class StockInfo {
  /// Creates a catalog entry for an NSE equity.
  const StockInfo({
    required this.symbol,
    required this.name,
    required this.prevClose,
    this.exchange = 'NSE',
  });

  final String symbol;
  final String name;
  final String exchange;
  final Money prevClose;
}

/// Fixed catalog of the 10 supported NSE equities and NSE tick-size rules.
abstract final class StockCatalog {
  /// NSE minimum price movement in paise (₹0.05).
  static const int tickSizePaise = 5;

  /// Supported NSE stocks with their starting / previous close prices.
  static const List<StockInfo> stocks = [
    StockInfo(
      symbol: 'RELIANCE',
      name: 'Reliance Industries',
      prevClose: Money.fromRupees(2950),
    ),
    StockInfo(
      symbol: 'TCS',
      name: 'Tata Consultancy Services',
      prevClose: Money.fromRupees(4100),
    ),
    StockInfo(
      symbol: 'INFY',
      name: 'Infosys',
      prevClose: Money.fromRupees(1850),
    ),
    StockInfo(
      symbol: 'HDFCBANK',
      name: 'HDFC Bank',
      prevClose: Money.fromRupees(1720),
    ),
    StockInfo(
      symbol: 'ICICIBANK',
      name: 'ICICI Bank',
      prevClose: Money.fromRupees(1280),
    ),
    StockInfo(
      symbol: 'SBIN',
      name: 'State Bank of India',
      prevClose: Money.fromRupees(820),
    ),
    StockInfo(
      symbol: 'ITC',
      name: 'ITC',
      prevClose: Money.fromRupees(465),
    ),
    StockInfo(
      symbol: 'LT',
      name: 'Larsen & Toubro',
      prevClose: Money.fromRupees(3650),
    ),
    StockInfo(
      symbol: 'BHARTIARTL',
      name: 'Bharti Airtel',
      prevClose: Money.fromRupees(1650),
    ),
    StockInfo(
      symbol: 'AXISBANK',
      name: 'Axis Bank',
      prevClose: Money.fromRupees(1180),
    ),
  ];

  static final Map<String, StockInfo> _bySymbol = {
    for (final stock in stocks) stock.symbol: stock,
  };

  /// Returns the [StockInfo] for [symbol], or `null` if unknown.
  static StockInfo? bySymbol(String symbol) => _bySymbol[symbol];

  /// Ordered list of supported stock symbols.
  static List<String> get symbols => [for (final s in stocks) s.symbol];
}
