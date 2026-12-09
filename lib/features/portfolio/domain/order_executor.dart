import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/feed/quote.dart';
import 'package:trading_app/feed/stock_catalog.dart';

import 'holding.dart';
import 'order.dart';
import 'portfolio_state.dart';
import 'wallet.dart';

/// Typed validation or execution failure categories returned by [OrderExecutor].
enum OrderFailureReason {
  invalidSymbol,
  invalidQuantity,
  quantityTooLarge,
  insufficientBalance,
  insufficientHoldings,
  invalidPrice,
}

/// Result of attempting to execute a market order against a [PortfolioState].
sealed class OrderExecutionResult extends Equatable {
  const OrderExecutionResult();
}

/// Successful execution carrying the updated [nextState] and executed [order].
final class OrderSuccess extends OrderExecutionResult {
  /// Creates an [OrderSuccess] with [nextState] and [order].
  const OrderSuccess({
    required this.nextState,
    required this.order,
  });

  final PortfolioState nextState;
  final Order order;

  @override
  List<Object?> get props => [nextState, order];
}

/// Rejected execution carrying a typed [reason] and user-facing [message].
final class OrderFailure extends OrderExecutionResult {
  /// Creates an [OrderFailure] with [reason] and inline [message].
  const OrderFailure({
    required this.reason,
    required this.message,
  });

  final OrderFailureReason reason;
  final String message;

  @override
  List<Object?> get props => [reason, message];
}

/// Pure domain engine validating and executing simulated market orders without I/O.
abstract final class OrderExecutor {
  /// Maximum shares allowed in a single order to prevent integer overflow.
  static const int maxOrderQuantity = 10000;

  /// Validates and executes [request] against [state] using [quote] at [now].
  static OrderExecutionResult execute(
    PortfolioState state,
    OrderRequest request,
    Quote quote,
    DateTime now, {
    String? orderId,
  }) {
    if (request.symbol != quote.symbol ||
        StockCatalog.bySymbol(request.symbol) == null) {
      return const OrderFailure(
        reason: OrderFailureReason.invalidSymbol,
        message: 'Unsupported stock symbol',
      );
    }

    if (quote.ltp.paise <= 0) {
      return const OrderFailure(
        reason: OrderFailureReason.invalidPrice,
        message: 'Invalid market price',
      );
    }

    if (request.qty < 1) {
      return const OrderFailure(
        reason: OrderFailureReason.invalidQuantity,
        message: 'Quantity must be at least 1',
      );
    }

    if (request.qty > maxOrderQuantity) {
      return const OrderFailure(
        reason: OrderFailureReason.quantityTooLarge,
        message: 'Maximum quantity is 10,000',
      );
    }

    final orderValue = quote.ltp * request.qty;
    final nextHoldings = Map<String, Holding>.of(state.holdings);
    final Wallet nextWallet;

    switch (request.side) {
      case OrderSide.buy:
        if (orderValue > state.wallet.balance) {
          return const OrderFailure(
            reason: OrderFailureReason.insufficientBalance,
            message: 'Insufficient balance',
          );
        }
        nextWallet = Wallet(balance: state.wallet.balance - orderValue);
        final existing = nextHoldings[request.symbol];
        nextHoldings[request.symbol] = existing == null
            ? Holding(
                symbol: request.symbol,
                qty: request.qty,
                invested: orderValue,
              )
            : Holding(
                symbol: request.symbol,
                qty: existing.qty + request.qty,
                invested: existing.invested + orderValue,
              );

      case OrderSide.sell:
        final existing = nextHoldings[request.symbol];
        final heldQty = existing?.qty ?? 0;
        if (request.qty > heldQty) {
          return OrderFailure(
            reason: OrderFailureReason.insufficientHoldings,
            message: 'You hold only $heldQty shares',
          );
        }
        nextWallet = Wallet(balance: state.wallet.balance + orderValue);
        if (request.qty == heldQty) {
          nextHoldings.remove(request.symbol);
        } else {
          final investedRemovedPaise = divideHalfAwayFromZero(
            existing!.invested.paise * request.qty,
            heldQty,
          );
          nextHoldings[request.symbol] = Holding(
            symbol: request.symbol,
            qty: heldQty - request.qty,
            invested: existing.invested - Money(investedRemovedPaise),
          );
        }
    }

    final executedOrder = Order(
      id: orderId ?? _buildOrderId(now, state.orders.length + 1),
      symbol: request.symbol,
      side: request.side,
      qty: request.qty,
      price: quote.ltp,
      executedAt: now,
    );

    final nextState = PortfolioState(
      wallet: nextWallet,
      holdings: nextHoldings,
      orders: [...state.orders, executedOrder],
    );

    return OrderSuccess(nextState: nextState, order: executedOrder);
  }

  static String _buildOrderId(DateTime now, int sequence) {
    final ts = now.millisecondsSinceEpoch.toString();
    final seq = sequence.toString().padLeft(4, '0');
    return 'ORD-$ts-$seq';
  }
}
