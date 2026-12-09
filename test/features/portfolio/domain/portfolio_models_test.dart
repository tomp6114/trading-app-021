import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_state.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';

void main() {
  group('Wallet', () {
    test('starts at ₹10,00,000.00 and serializes strictly with int paise', () {
      const wallet = Wallet.initial();
      expect(wallet.balance, const Money.fromRupees(1000000));

      final restored = Wallet.fromJson(wallet.toJson());
      expect(restored, wallet);

      expect(() => Wallet.fromJson({'balancePaise': 100.5}), throwsFormatException);
      expect(() => Wallet.fromJson({'balancePaise': -1}), throwsFormatException);
    });
  });

  group('Holding', () {
    test('derives average cost with half-away-from-zero rounding and computes P&L', () {
      // 10001 paise / 2 shares = 5000.5 -> 5001 paise
      const holding = Holding(
        symbol: 'RELIANCE',
        qty: 2,
        invested: Money(10001),
      );
      expect(holding.averageCost, const Money(5001));
      expect(holding.currentValue(const Money(6000)), const Money(12000));
      expect(holding.pnl(const Money(6000)), const Money(1999));
      expect(holding.pnlBps(const Money(6000)), 1999);

      final json = holding.toJson();
      expect(json.containsKey('averageCost'), isFalse);
      expect(Holding.fromJson(json), holding);
    });
  });

  group('Order & PortfolioState', () {
    test('round-trips complete PortfolioState JSON cleanly', () {
      final order = Order(
        id: 'ORD-1',
        symbol: 'TCS',
        side: OrderSide.buy,
        qty: 5,
        price: const Money.fromRupees(4100),
        executedAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      );
      final state = PortfolioState(
        wallet: const Wallet(balance: Money.fromRupees(979500)),
        holdings: {
          'TCS': const Holding(
            symbol: 'TCS',
            qty: 5,
            invested: Money.fromRupees(20500),
          ),
        },
        orders: [order],
      );

      final restored = PortfolioState.fromJson(state.toJson());
      expect(restored, state);
      expect(order.value, const Money.fromRupees(20500));
    });

    test('rejects corrupt JSON fields cleanly', () {
      expect(
        () => PortfolioState.fromJson({'wallet': {}, 'holdings': [], 'orders': []}),
        throwsFormatException,
      );
      expect(
        () => Order.fromJson({
          'id': '1',
          'symbol': 'TCS',
          'side': 'hold',
          'qty': 1,
          'pricePaise': 100,
          'executedAtMs': 1,
        }),
        throwsFormatException,
      );
    });
  });
}
