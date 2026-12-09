import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/order_executor.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_state.dart';

/// Immutable validation result for the Buy/Sell ticket quantity input.
class TicketValidationResult extends Equatable {
  const TicketValidationResult._({
    required this.parsedQty,
    required this.orderValue,
    required this.errorMessage,
  });

  /// Valid quantity with computed [orderValue] and no error.
  const TicketValidationResult.valid({
    required int qty,
    required Money orderValue,
  }) : this._(
          parsedQty: qty,
          orderValue: orderValue,
          errorMessage: null,
        );

  /// Invalid input with optional [parsedQty] and [orderValue], plus inline [errorMessage].
  const TicketValidationResult.invalid({
    required String errorMessage,
    int? parsedQty,
    Money? orderValue,
  }) : this._(
          parsedQty: parsedQty,
          orderValue: orderValue,
          errorMessage: errorMessage,
        );

  final int? parsedQty;
  final Money? orderValue;
  final String? errorMessage;

  bool get isValid => errorMessage == null && parsedQty != null;

  @override
  List<Object?> get props => [parsedQty, orderValue, errorMessage];
}

/// Validates ticket quantity text against order bounds, wallet balance, and held shares.
abstract final class TicketValidator {
  static const String enterWholeNumberMessage = 'Enter a whole number';
  static const String minQuantityMessage = 'Quantity must be at least 1';
  static const String maxQuantityMessage = 'Maximum quantity is 10,000';
  static const String insufficientBalanceMessage = 'Insufficient balance';

  static String insufficientHoldingsMessage(int heldQty) =>
      'You hold only $heldQty shares';

  /// Parses [rawQty] with `int.tryParse` and validates against [ltp] and [portfolio].
  static TicketValidationResult validate({
    required String rawQty,
    required OrderSide side,
    required String symbol,
    required Money ltp,
    required PortfolioState portfolio,
  }) {
    final trimmed = rawQty.trim();
    final qty = int.tryParse(trimmed);
    if (qty == null) {
      return const TicketValidationResult.invalid(
        errorMessage: enterWholeNumberMessage,
      );
    }

    if (qty < 1) {
      return TicketValidationResult.invalid(
        parsedQty: qty,
        errorMessage: minQuantityMessage,
      );
    }

    if (qty > OrderExecutor.maxOrderQuantity) {
      return TicketValidationResult.invalid(
        parsedQty: qty,
        orderValue: ltp * qty,
        errorMessage: maxQuantityMessage,
      );
    }

    final orderValue = ltp * qty;

    switch (side) {
      case OrderSide.buy:
        if (orderValue > portfolio.wallet.balance) {
          return TicketValidationResult.invalid(
            parsedQty: qty,
            orderValue: orderValue,
            errorMessage: insufficientBalanceMessage,
          );
        }
      case OrderSide.sell:
        final held = portfolio.heldQty(symbol);
        if (qty > held) {
          return TicketValidationResult.invalid(
            parsedQty: qty,
            orderValue: orderValue,
            errorMessage: insufficientHoldingsMessage(held),
          );
        }
    }

    return TicketValidationResult.valid(qty: qty, orderValue: orderValue);
  }
}
