import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/percent.dart';

/// Immutable live market quote snapshot for a single equity symbol.
class Quote extends Equatable {
  /// Creates a [Quote] for [symbol] with [ltp] and [prevClose] in paise.
  const Quote({
    required this.symbol,
    required this.ltp,
    required this.prevClose,
  });

  final String symbol;
  final Money ltp;
  final Money prevClose;

  /// Absolute change from previous close (`ltp - prevClose`).
  Money get change => ltp - prevClose;

  /// Percentage change from previous close in integer basis points.
  int get changeBps => percentChangeBps(ltp, prevClose);

  /// Returns a copy with an updated last traded price.
  Quote copyWith({Money? ltp}) {
    return Quote(
      symbol: symbol,
      ltp: ltp ?? this.ltp,
      prevClose: prevClose,
    );
  }

  @override
  List<Object?> get props => [symbol, ltp, prevClose];
}
