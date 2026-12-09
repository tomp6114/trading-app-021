import 'package:flutter/foundation.dart';

/// Divides [numerator] by [denominator] and rounds half-away-from-zero to an integer.
int divideHalfAwayFromZero(int numerator, int denominator) {
  if (denominator == 0) {
    throw ArgumentError.value(denominator, 'denominator', 'Must not be zero');
  }
  if (numerator == 0) {
    return 0;
  }
  final isNegative = (numerator < 0) ^ (denominator < 0);
  final absNum = numerator.abs();
  final absDen = denominator.abs();
  final quotient = absNum ~/ absDen;
  final remainder = absNum % absDen;
  final roundUp = remainder >= (absDen - remainder);
  final rounded = roundUp ? quotient + 1 : quotient;
  return isNegative ? -rounded : rounded;
}

/// Immutable monetary amount stored in integer paise without floating-point arithmetic.
@immutable
class Money implements Comparable<Money> {
  /// Creates a [Money] amount from integer [paise].
  const Money(this.paise);

  /// Creates a non-negative [Money] amount from whole [rupees] and [paise] (`0..99`).
  const Money.fromRupees(int rupees, [int paise = 0])
      : assert(rupees >= 0 && paise >= 0 && paise < 100),
        paise = rupees * 100 + paise;

  /// Zero monetary amount.
  static const Money zero = Money(0);

  /// Value in paise (1 INR = 100 paise).
  final int paise;

  bool get isZero => paise == 0;
  bool get isPositive => paise > 0;
  bool get isNegative => paise < 0;

  Money abs() => paise < 0 ? Money(-paise) : this;

  Money operator +(Money other) => Money(paise + other.paise);
  Money operator -(Money other) => Money(paise - other.paise);
  Money operator -() => Money(-paise);
  Money operator *(int factor) => Money(paise * factor);

  /// Divides this amount by [divisor] using half-away-from-zero rounding.
  Money dividedByRound(int divisor) =>
      Money(divideHalfAwayFromZero(paise, divisor));

  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => 'Money(${paise}p)';
}
