import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_state.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';
import 'package:trading_app/features/trade/validation/ticket_validator.dart';

void main() {
  final portfolio = PortfolioState(
    wallet: const Wallet(balance: Money.fromRupees(50000)),
    holdings: {
      'RELIANCE': const Holding(
        symbol: 'RELIANCE',
        qty: 7,
        invested: Money.fromRupees(20650),
      ),
    },
  );
  const ltp = Money.fromRupees(2950);

  group('TicketValidator', () {
    test('rejects empty, non-numeric, and fractional inputs', () {
      for (final input in ['', '   ', 'abc', '1.5', '10.0', '1e2']) {
        final result = TicketValidator.validate(
          rawQty: input,
          side: OrderSide.buy,
          symbol: 'RELIANCE',
          ltp: ltp,
          portfolio: portfolio,
        );
        expect(result.isValid, isFalse);
        expect(result.errorMessage, 'Enter a whole number');
      }
    });

    test('rejects zero and negative quantities', () {
      for (final input in ['0', '-1', ' -10 ']) {
        final result = TicketValidator.validate(
          rawQty: input,
          side: OrderSide.buy,
          symbol: 'RELIANCE',
          ltp: ltp,
          portfolio: portfolio,
        );
        expect(result.isValid, isFalse);
        expect(result.errorMessage, 'Quantity must be at least 1');
      }
    });

    test('rejects quantities above 10,000', () {
      final result = TicketValidator.validate(
        rawQty: '10001',
        side: OrderSide.buy,
        symbol: 'ITC',
        ltp: const Money.fromRupees(1),
        portfolio: portfolio,
      );
      expect(result.isValid, isFalse);
      expect(result.errorMessage, 'Maximum quantity is 10,000');
    });

    test('rejects buy exceeding balance and accepts affordable buy', () {
      final over = TicketValidator.validate(
        rawQty: '17', // 17 * 2950 = 50,150 > 50,000
        side: OrderSide.buy,
        symbol: 'RELIANCE',
        ltp: ltp,
        portfolio: portfolio,
      );
      expect(over.isValid, isFalse);
      expect(over.errorMessage, 'Insufficient balance');
      expect(over.orderValue, const Money.fromRupees(50150));

      final ok = TicketValidator.validate(
        rawQty: ' 16 ', // 16 * 2950 = 47,200 <= 50,000
        side: OrderSide.buy,
        symbol: 'RELIANCE',
        ltp: ltp,
        portfolio: portfolio,
      );
      expect(ok.isValid, isTrue);
      expect(ok.parsedQty, 16);
      expect(ok.orderValue, const Money.fromRupees(47200));
    });

    test('rejects sell exceeding held shares and accepts valid sell', () {
      final over = TicketValidator.validate(
        rawQty: '8',
        side: OrderSide.sell,
        symbol: 'RELIANCE',
        ltp: ltp,
        portfolio: portfolio,
      );
      expect(over.isValid, isFalse);
      expect(over.errorMessage, 'You hold only 7 shares');

      final unheld = TicketValidator.validate(
        rawQty: '1',
        side: OrderSide.sell,
        symbol: 'TCS',
        ltp: const Money.fromRupees(4100),
        portfolio: portfolio,
      );
      expect(unheld.isValid, isFalse);
      expect(unheld.errorMessage, 'You hold only 0 shares');

      final ok = TicketValidator.validate(
        rawQty: '7',
        side: OrderSide.sell,
        symbol: 'RELIANCE',
        ltp: ltp,
        portfolio: portfolio,
      );
      expect(ok.isValid, isTrue);
      expect(ok.parsedQty, 7);
    });
  });
}
