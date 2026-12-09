import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';

/// Tracks the user's simulated cash balance in integer paise.
class Wallet extends Equatable {
  /// Creates a [Wallet] with the given non-negative [balance].
  const Wallet({required this.balance});

  /// Default starting wallet balance of ₹10,00,000.00.
  static const Money initialBalance = Money.fromRupees(1000000);

  /// Creates a fresh wallet initialized to [initialBalance].
  const Wallet.initial() : balance = initialBalance;

  final Money balance;

  /// Serializes this wallet using integer paise.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'balancePaise': balance.paise,
      };

  /// Deserializes a [Wallet], throwing [FormatException] on invalid data.
  factory Wallet.fromJson(Map<String, dynamic> json) {
    final balancePaise = json['balancePaise'];
    if (balancePaise is! int || balancePaise < 0) {
      throw const FormatException('Invalid wallet balancePaise');
    }
    return Wallet(balance: Money(balancePaise));
  }

  @override
  List<Object?> get props => [balance];
}
