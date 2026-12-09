import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/percent.dart';

void main() {
  group('Money', () {
    test('constructs from paise and rupees accurately', () {
      expect(const Money(294560).paise, 294560);
      expect(const Money.fromRupees(2945, 60), const Money(294560));
      expect(const Money.fromRupees(1000000), const Money(100000000));
      expect(Money.zero.isZero, isTrue);
    });

    test('supports arithmetic and unary negation', () {
      const a = Money(15000);
      const b = Money(4550);

      expect(a + b, const Money(19550));
      expect(a - b, const Money(10450));
      expect(b - a, const Money(-10450));
      expect(-a, const Money(-15000));
      expect(b * 3, const Money(13650));
      expect((b - a).abs(), const Money(10450));
    });

    test('supports equality and ordering comparisons', () {
      const low = Money(100);
      const high = Money(250);
      const sameLow = Money(100);

      expect(low == sameLow, isTrue);
      expect(low.hashCode, sameLow.hashCode);
      expect(low < high, isTrue);
      expect(low <= sameLow, isTrue);
      expect(high > low, isTrue);
      expect(high >= low, isTrue);
      expect(low.compareTo(high), lessThan(0));
      expect(high.compareTo(low), greaterThan(0));
      expect(low.compareTo(sameLow), 0);
    });

    test('divides with half-away-from-zero rounding', () {
      expect(const Money(5).dividedByRound(2), const Money(3));
      expect(const Money(-5).dividedByRound(2), const Money(-3));
      expect(const Money(4).dividedByRound(2), const Money(2));
      expect(const Money(1).dividedByRound(3), const Money(0));
      expect(const Money(2).dividedByRound(3), const Money(1));
      expect(() => const Money(10).dividedByRound(0), throwsArgumentError);
    });
  });

  group('divideHalfAwayFromZero', () {
    test('handles exact halves and odd/even denominators symmetrically', () {
      expect(divideHalfAwayFromZero(0, 7), 0);
      expect(divideHalfAwayFromZero(1, 2), 1);
      expect(divideHalfAwayFromZero(-1, 2), -1);
      expect(divideHalfAwayFromZero(3, 2), 2);
      expect(divideHalfAwayFromZero(-3, 2), -2);
      expect(divideHalfAwayFromZero(2, 5), 0);
      expect(divideHalfAwayFromZero(3, 5), 1);
      expect(divideHalfAwayFromZero(-3, 5), -1);
      expect(divideHalfAwayFromZero(5, -2), -3);
      expect(() => divideHalfAwayFromZero(10, 0), throwsArgumentError);
    });
  });

  group('basis-point percent helpers', () {
    test('computes bps with half-away-from-zero rounding', () {
      expect(basisPointsOf(3420, 291140), 117);
      expect(basisPointsOf(-1845, 186055), -99);
      expect(basisPointsOf(1, 20000), 1);
      expect(basisPointsOf(-1, 20000), -1);
      expect(basisPointsOf(3, 20000), 2);
      expect(basisPointsOf(-3, 20000), -2);
    });

    test('guards division by zero', () {
      expect(basisPointsOf(100, 0), 0);
      expect(basisPointsOf(0, 0), 0);
      expect(percentChangeBps(const Money(10000), Money.zero), 0);
      expect(pnlPercentBps(const Money(5000), Money.zero), 0);
    });

    test('computes percentChangeBps and pnlPercentBps', () {
      expect(
        percentChangeBps(
          const Money.fromRupees(2945, 60),
          const Money.fromRupees(2911, 40),
        ),
        117,
      );
      expect(
        pnlPercentBps(
          const Money.fromRupees(46440, 50),
          const Money.fromRupees(482500),
        ),
        962,
      );
    });
  });
}
