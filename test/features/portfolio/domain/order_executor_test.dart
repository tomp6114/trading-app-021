import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/order_executor.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_state.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';
import 'package:trading_app/feed/quote.dart';

void main() {
  final now = DateTime(2026, 12, 10, 10, 30);

  Quote quoteFor(String symbol, Money ltp, [Money? prevClose]) {
    return Quote(symbol: symbol, ltp: ltp, prevClose: prevClose ?? ltp);
  }

  group('OrderExecutor', () {
    test('executes buy order, debits wallet, creates holding, and appends order', () {
      final initial = PortfolioState.initial();
      final result = OrderExecutor.execute(
        initial,
        const OrderRequest(symbol: 'RELIANCE', side: OrderSide.buy, qty: 10),
        quoteFor('RELIANCE', const Money.fromRupees(2950)),
        now,
      );

      expect(result, isA<OrderSuccess>());
      final success = result as OrderSuccess;
      expect(
        success.nextState.wallet.balance,
        const Money.fromRupees(970500),
      );
      expect(
        success.nextState.holdingOf('RELIANCE'),
        const Holding(
          symbol: 'RELIANCE',
          qty: 10,
          invested: Money.fromRupees(29500),
        ),
      );
      expect(success.nextState.orders, [success.order]);
      expect(success.order.value, const Money.fromRupees(29500));
    });

    test('aggregates multiple buys and derives weighted average cost', () {
      final first = (OrderExecutor.execute(
        PortfolioState.initial(),
        const OrderRequest(symbol: 'TCS', side: OrderSide.buy, qty: 2),
        quoteFor('TCS', const Money.fromRupees(4000)),
        now,
      ) as OrderSuccess)
          .nextState;

      final second = (OrderExecutor.execute(
        first,
        const OrderRequest(symbol: 'TCS', side: OrderSide.buy, qty: 1),
        quoteFor('TCS', const Money.fromRupees(4100)),
        now.add(const Duration(seconds: 5)),
      ) as OrderSuccess)
          .nextState;

      final holding = second.holdingOf('TCS')!;
      expect(holding.qty, 3);
      expect(holding.invested, const Money.fromRupees(12100));
      // 1210000 / 3 = 403333.33... -> 403333 paise (₹4,033.33)
      expect(holding.averageCost, const Money(403333));
      expect(second.orders.length, 2);
    });

    test('executes partial sell using integer half-away-from-zero invested reduction', () {
      final state = PortfolioState(
        wallet: const Wallet(balance: Money.fromRupees(500000)),
        holdings: {
          // 3 shares @ total invested 10000 paise -> sell 1 removes round(10000*1/3)=3333p
          'INFY': const Holding(
            symbol: 'INFY',
            qty: 3,
            invested: Money(10000),
          ),
        },
      );

      final result = OrderExecutor.execute(
        state,
        const OrderRequest(symbol: 'INFY', side: OrderSide.sell, qty: 1),
        quoteFor('INFY', const Money(4000)),
        now,
      );

      expect(result, isA<OrderSuccess>());
      final next = (result as OrderSuccess).nextState;
      expect(next.wallet.balance, const Money(50004000));
      expect(
        next.holdingOf('INFY'),
        const Holding(
          symbol: 'INFY',
          qty: 2,
          invested: Money(6667),
        ),
      );
    });

    test('removes holding completely when selling all held shares', () {
      final state = PortfolioState(
        wallet: const Wallet(balance: Money.fromRupees(900000)),
        holdings: {
          'ITC': const Holding(
            symbol: 'ITC',
            qty: 100,
            invested: Money.fromRupees(46500),
          ),
        },
      );

      final result = OrderExecutor.execute(
        state,
        const OrderRequest(symbol: 'ITC', side: OrderSide.sell, qty: 100),
        quoteFor('ITC', const Money.fromRupees(480)),
        now,
      );

      expect(result, isA<OrderSuccess>());
      final next = (result as OrderSuccess).nextState;
      expect(next.wallet.balance, const Money.fromRupees(948000));
      expect(next.holdingOf('ITC'), isNull);
      expect(next.heldQty('ITC'), 0);
    });

    test('rejects buy exceeding available wallet balance', () {
      final state = PortfolioState(
        wallet: const Wallet(balance: Money.fromRupees(5000)),
      );

      final result = OrderExecutor.execute(
        state,
        const OrderRequest(symbol: 'RELIANCE', side: OrderSide.buy, qty: 2),
        quoteFor('RELIANCE', const Money.fromRupees(2950)),
        now,
      );

      expect(
        result,
        const OrderFailure(
          reason: OrderFailureReason.insufficientBalance,
          message: 'Insufficient balance',
        ),
      );
    });

    test('rejects oversell with held share count', () {
      final state = PortfolioState(
        wallet: const Wallet.initial(),
        holdings: {
          'SBIN': const Holding(
            symbol: 'SBIN',
            qty: 4,
            invested: Money.fromRupees(3280),
          ),
        },
      );

      final oversell = OrderExecutor.execute(
        state,
        const OrderRequest(symbol: 'SBIN', side: OrderSide.sell, qty: 5),
        quoteFor('SBIN', const Money.fromRupees(820)),
        now,
      );
      expect(
        oversell,
        const OrderFailure(
          reason: OrderFailureReason.insufficientHoldings,
          message: 'You hold only 4 shares',
        ),
      );

      final unheld = OrderExecutor.execute(
        state,
        const OrderRequest(symbol: 'LT', side: OrderSide.sell, qty: 1),
        quoteFor('LT', const Money.fromRupees(3650)),
        now,
      );
      expect(
        unheld,
        const OrderFailure(
          reason: OrderFailureReason.insufficientHoldings,
          message: 'You hold only 0 shares',
        ),
      );
    });

    test('rejects invalid quantities and unsupported symbols', () {
      final initial = PortfolioState.initial();

      expect(
        OrderExecutor.execute(
          initial,
          const OrderRequest(symbol: 'ITC', side: OrderSide.buy, qty: 0),
          quoteFor('ITC', const Money.fromRupees(465)),
          now,
        ),
        const OrderFailure(
          reason: OrderFailureReason.invalidQuantity,
          message: 'Quantity must be at least 1',
        ),
      );

      expect(
        OrderExecutor.execute(
          initial,
          const OrderRequest(symbol: 'ITC', side: OrderSide.buy, qty: 10001),
          quoteFor('ITC', const Money.fromRupees(465)),
          now,
        ),
        const OrderFailure(
          reason: OrderFailureReason.quantityTooLarge,
          message: 'Maximum quantity is 10,000',
        ),
      );

      expect(
        OrderExecutor.execute(
          initial,
          const OrderRequest(symbol: 'UNKNOWN', side: OrderSide.buy, qty: 1),
          quoteFor('UNKNOWN', const Money.fromRupees(100)),
          now,
        ),
        isA<OrderFailure>().having(
          (f) => f.reason,
          'reason',
          OrderFailureReason.invalidSymbol,
        ),
      );
    });
  });
}
