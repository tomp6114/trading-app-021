import 'money.dart';

/// Computes `delta / base` in integer basis points (100 bps = 1.00%), returning 0 if [base] is 0.
int basisPointsOf(int delta, int base) {
  if (base == 0 || delta == 0) {
    return 0;
  }
  return divideHalfAwayFromZero(delta * 10000, base);
}

/// Computes `(current - reference) / reference` in basis points, returning 0 if [reference] is zero.
int percentChangeBps(Money current, Money reference) {
  return basisPointsOf(current.paise - reference.paise, reference.paise);
}

/// Computes `pnl / invested` in basis points, returning 0 if [invested] is zero.
int pnlPercentBps(Money pnl, Money invested) {
  return basisPointsOf(pnl.paise, invested.paise);
}
