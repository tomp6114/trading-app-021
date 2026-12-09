import 'package:intl/intl.dart';
import 'package:trading_app/core/money/money.dart';

/// Formats integer [Money] amounts and basis-point percentages using Indian numbering.
abstract final class InrFormatter {
  static final NumberFormat _indianGrouping = NumberFormat('#,##,##0', 'en_IN');

  /// Formats [money] with `₹` prefix and 2 decimals (e.g. `₹1,23,456.78`, `-₹2,195.00`).
  static String format(Money money) {
    final sign = money.isNegative ? '-' : '';
    return '$sign₹${_formatAbsAmount(money.paise)}';
  }

  /// Formats [money] with an explicit `+` or `-` before `₹` (e.g. `+₹46,440.50`, `₹0.00`).
  static String formatSigned(Money money) {
    if (money.isZero) {
      return '₹0.00';
    }
    final sign = money.isPositive ? '+' : '-';
    return '$sign₹${_formatAbsAmount(money.paise)}';
  }

  /// Formats [money] with an explicit `+` or `-` and no `₹` prefix (e.g. `+34.20`, `-18.45`).
  static String formatSignedAmount(Money money) {
    if (money.isZero) {
      return '0.00';
    }
    final sign = money.isPositive ? '+' : '-';
    return '$sign${_formatAbsAmount(money.paise)}';
  }

  /// Formats integer basis points as a percentage (e.g. `117` -> `+1.17%`, `-99` -> `-0.99%`).
  static String formatBps(int bps, {bool signed = true}) {
    final absBps = bps.abs();
    final whole = absBps ~/ 100;
    final frac = (absBps % 100).toString().padLeft(2, '0');
    if (!signed || bps == 0) {
      return '$whole.$frac%';
    }
    final sign = bps > 0 ? '+' : '-';
    return '$sign$whole.$frac%';
  }

  /// Formats basis points with directional arrow (e.g. `+1.17% ▲`, `-0.99% ▼`, `0.00%`).
  static String formatBpsWithArrow(int bps) {
    final pct = formatBps(bps);
    if (bps > 0) {
      return '$pct ▲';
    }
    if (bps < 0) {
      return '$pct ▼';
    }
    return pct;
  }

  /// Formats a quote price change and percent with arrow (e.g. `+34.20 (+1.17%) ▲`).
  static String formatChangeWithBps(Money change, int bps) {
    final amount = formatSignedAmount(change);
    final pct = formatBps(bps);
    if (change.isPositive) {
      return '$amount ($pct) ▲';
    }
    if (change.isNegative) {
      return '$amount ($pct) ▼';
    }
    return '$amount ($pct)';
  }

  /// Formats P&L currency and percent with arrow (e.g. `+₹46,440.50 (+9.62%) ▲`).
  static String formatPnlWithBps(Money pnl, int bps) {
    final amount = formatSigned(pnl);
    final pct = formatBps(bps);
    if (pnl.isPositive) {
      return '$amount ($pct) ▲';
    }
    if (pnl.isNegative) {
      return '$amount ($pct) ▼';
    }
    return '$amount ($pct)';
  }

  static String _formatAbsAmount(int paise) {
    final absPaise = paise.abs();
    final wholeRupees = absPaise ~/ 100;
    final remPaise = (absPaise % 100).toString().padLeft(2, '0');
    return '${_indianGrouping.format(wholeRupees)}.$remPaise';
  }
}
