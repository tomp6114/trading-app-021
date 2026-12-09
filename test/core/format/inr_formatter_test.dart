import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/format/inr_formatter.dart';
import 'package:trading_app/core/money/money.dart';

void main() {
  group('InrFormatter.format', () {
    test('formats Indian grouping with rupee symbol and 2 decimals', () {
      expect(InrFormatter.format(Money.zero), '₹0.00');
      expect(InrFormatter.format(const Money(5)), '₹0.05');
      expect(InrFormatter.format(const Money.fromRupees(465)), '₹465.00');
      expect(InrFormatter.format(const Money.fromRupees(2945, 60)), '₹2,945.60');
      expect(
        InrFormatter.format(const Money.fromRupees(123456, 78)),
        '₹1,23,456.78',
      );
      expect(
        InrFormatter.format(const Money.fromRupees(1000000)),
        '₹10,00,000.00',
      );
      expect(
        InrFormatter.format(const Money.fromRupees(12345678, 90)),
        '₹1,23,45,678.90',
      );
      expect(
        InrFormatter.format(const Money(-219500)),
        '-₹2,195.00',
      );
    });
  });

  group('InrFormatter.formatSigned & formatSignedAmount', () {
    test('includes explicit sign on non-zero amounts', () {
      expect(InrFormatter.formatSigned(Money.zero), '₹0.00');
      expect(
        InrFormatter.formatSigned(const Money.fromRupees(46440, 50)),
        '+₹46,440.50',
      );
      expect(
        InrFormatter.formatSigned(const Money(-219500)),
        '-₹2,195.00',
      );

      expect(InrFormatter.formatSignedAmount(Money.zero), '0.00');
      expect(
        InrFormatter.formatSignedAmount(const Money.fromRupees(34, 20)),
        '+34.20',
      );
      expect(
        InrFormatter.formatSignedAmount(const Money(-1845)),
        '-18.45',
      );
    });
  });

  group('InrFormatter basis points & directional arrows', () {
    test('formats bps percentages accurately', () {
      expect(InrFormatter.formatBps(0), '0.00%');
      expect(InrFormatter.formatBps(117), '+1.17%');
      expect(InrFormatter.formatBps(-99), '-0.99%');
      expect(InrFormatter.formatBps(962, signed: false), '9.62%');
      expect(InrFormatter.formatBpsWithArrow(117), '+1.17% ▲');
      expect(InrFormatter.formatBpsWithArrow(-99), '-0.99% ▼');
      expect(InrFormatter.formatBpsWithArrow(0), '0.00%');
    });

    test('formats quote changes and P&L strings with arrows', () {
      expect(
        InrFormatter.formatChangeWithBps(const Money(3420), 117),
        '+34.20 (+1.17%) ▲',
      );
      expect(
        InrFormatter.formatChangeWithBps(const Money(-1845), -99),
        '-18.45 (-0.99%) ▼',
      );
      expect(
        InrFormatter.formatChangeWithBps(Money.zero, 0),
        '0.00 (0.00%)',
      );

      expect(
        InrFormatter.formatPnlWithBps(const Money(4644050), 962),
        '+₹46,440.50 (+9.62%) ▲',
      );
      expect(
        InrFormatter.formatPnlWithBps(const Money(-219500), -233),
        '-₹2,195.00 (-2.33%) ▼',
      );
      expect(
        InrFormatter.formatPnlWithBps(Money.zero, 0),
        '₹0.00 (0.00%)',
      );
    });
  });
}
