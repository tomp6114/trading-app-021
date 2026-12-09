import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';

/// Trade direction for an equity market order.
enum OrderSide { buy, sell }

/// Immutable input intent passed to `OrderExecutor.execute`.
class OrderRequest extends Equatable {
  /// Creates an [OrderRequest] for [qty] shares of [symbol] on [side].
  const OrderRequest({
    required this.symbol,
    required this.side,
    required this.qty,
  });

  final String symbol;
  final OrderSide side;
  final int qty;

  @override
  List<Object?> get props => [symbol, side, qty];
}

/// Immutable record of an executed market order.
class Order extends Equatable {
  /// Creates an executed [Order] at [price] paise per share.
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.qty,
    required this.price,
    required this.executedAt,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int qty;
  final Money price;
  final DateTime executedAt;

  /// Total trade value (`price * qty`).
  Money get value => price * qty;

  /// Serializes this order using integer paise and epoch milliseconds.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'qty': qty,
        'pricePaise': price.paise,
        'executedAtMs': executedAt.millisecondsSinceEpoch,
      };

  /// Deserializes an [Order], throwing [FormatException] on invalid data.
  factory Order.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final symbol = json['symbol'];
    final sideName = json['side'];
    final qty = json['qty'];
    final pricePaise = json['pricePaise'];
    final executedAtMs = json['executedAtMs'];

    if (id is! String || id.isEmpty) {
      throw const FormatException('Invalid order id');
    }
    if (symbol is! String || symbol.isEmpty) {
      throw const FormatException('Invalid order symbol');
    }
    final OrderSide side;
    if (sideName == OrderSide.buy.name) {
      side = OrderSide.buy;
    } else if (sideName == OrderSide.sell.name) {
      side = OrderSide.sell;
    } else {
      throw const FormatException('Invalid order side');
    }
    if (qty is! int || qty <= 0) {
      throw const FormatException('Invalid order qty');
    }
    if (pricePaise is! int || pricePaise <= 0) {
      throw const FormatException('Invalid order pricePaise');
    }
    if (executedAtMs is! int) {
      throw const FormatException('Invalid order executedAtMs');
    }

    return Order(
      id: id,
      symbol: symbol,
      side: side,
      qty: qty,
      price: Money(pricePaise),
      executedAt: DateTime.fromMillisecondsSinceEpoch(executedAtMs),
    );
  }

  @override
  List<Object?> get props => [id, symbol, side, qty, price, executedAt];
}
