import 'package:equatable/equatable.dart';

import 'holding.dart';
import 'order.dart';
import 'wallet.dart';

/// Immutable snapshot of the user's wallet, open holdings, and order history.
class PortfolioState extends Equatable {
  /// Creates a [PortfolioState] with unmodifiable collections.
  PortfolioState({
    required this.wallet,
    Map<String, Holding> holdings = const {},
    List<Order> orders = const [],
  })  : holdings = Map.unmodifiable(holdings),
        orders = List.unmodifiable(orders);

  /// Creates the default starting portfolio with ₹10,00,000.00 and no holdings/orders.
  factory PortfolioState.initial() {
    return PortfolioState(wallet: const Wallet.initial());
  }

  final Wallet wallet;
  final Map<String, Holding> holdings;
  final List<Order> orders;

  /// Returns the open holding for [symbol], or `null` if none is held.
  Holding? holdingOf(String symbol) => holdings[symbol];

  /// Returns held share count for [symbol], or `0` if not held.
  int heldQty(String symbol) => holdings[symbol]?.qty ?? 0;

  /// Serializes wallet, holdings, and orders as one JSON object.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'wallet': wallet.toJson(),
        'holdings': [
          for (final holding in holdings.values) holding.toJson(),
        ],
        'orders': [
          for (final order in orders) order.toJson(),
        ],
      };

  /// Deserializes a [PortfolioState], throwing [FormatException] on invalid structure.
  factory PortfolioState.fromJson(Map<String, dynamic> json) {
    final walletJson = json['wallet'];
    final holdingsJson = json['holdings'];
    final ordersJson = json['orders'];

    if (walletJson is! Map<String, dynamic>) {
      throw const FormatException('Invalid portfolio wallet');
    }
    if (holdingsJson is! List) {
      throw const FormatException('Invalid portfolio holdings');
    }
    if (ordersJson is! List) {
      throw const FormatException('Invalid portfolio orders');
    }

    final wallet = Wallet.fromJson(walletJson);
    final holdings = <String, Holding>{};
    for (final entry in holdingsJson) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Invalid holding entry');
      }
      final holding = Holding.fromJson(entry);
      holdings[holding.symbol] = holding;
    }

    final orders = <Order>[];
    for (final entry in ordersJson) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Invalid order entry');
      }
      orders.add(Order.fromJson(entry));
    }

    return PortfolioState(
      wallet: wallet,
      holdings: holdings,
      orders: orders,
    );
  }

  @override
  List<Object?> get props => [wallet, holdings, orders];
}
