import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/percent.dart';

/// Represents an open equity position storing quantity and total invested paise.
class Holding extends Equatable {
  /// Creates a [Holding] for [symbol] with positive [qty] and non-negative [invested].
  const Holding({
    required this.symbol,
    required this.qty,
    required this.invested,
  }) : assert(qty > 0);

  final String symbol;
  final int qty;
  final Money invested;

  /// Derived average buy cost per share (`invested / qty`, rounded half-away-from-zero).
  Money get averageCost => invested.dividedByRound(qty);

  /// Current market value at [ltp].
  Money currentValue(Money ltp) => ltp * qty;

  /// Unrealized profit or loss at [ltp].
  Money pnl(Money ltp) => currentValue(ltp) - invested;

  /// Unrealized P&L percentage in integer basis points relative to [invested].
  int pnlBps(Money ltp) => pnlPercentBps(pnl(ltp), invested);

  /// Serializes this holding without persisting derived average cost.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'symbol': symbol,
        'qty': qty,
        'investedPaise': invested.paise,
      };

  /// Deserializes a [Holding], throwing [FormatException] on invalid data.
  factory Holding.fromJson(Map<String, dynamic> json) {
    final symbol = json['symbol'];
    final qty = json['qty'];
    final investedPaise = json['investedPaise'];
    if (symbol is! String || symbol.isEmpty) {
      throw const FormatException('Invalid holding symbol');
    }
    if (qty is! int || qty <= 0) {
      throw const FormatException('Invalid holding qty');
    }
    if (investedPaise is! int || investedPaise < 0) {
      throw const FormatException('Invalid holding investedPaise');
    }
    return Holding(
      symbol: symbol,
      qty: qty,
      invested: Money(investedPaise),
    );
  }

  @override
  List<Object?> get props => [symbol, qty, invested];
}
