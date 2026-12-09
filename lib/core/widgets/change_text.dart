import 'package:flutter/material.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_typography.dart';
import 'package:trading_app/core/format/inr_formatter.dart';
import 'package:trading_app/core/money/money.dart';

/// Display mode for [ChangeText].
enum ChangeTextFormat {
  /// Quote change and percentage with arrow, e.g. `+34.20 (+1.17%) ▲`.
  quoteChange,

  /// Percentage only with arrow, e.g. `+1.17% ▲`.
  percentOnly,

  /// Currency P&L and percentage with arrow, e.g. `+₹46,440.50 (+9.62%) ▲`.
  currencyPnl,
}

/// Displays signed price or P&L change with directional arrow, color, and tabular figures.
class ChangeText extends StatelessWidget {
  const ChangeText({
    required this.change,
    required this.changeBps,
    this.format = ChangeTextFormat.quoteChange,
    this.style,
    this.textAlign = TextAlign.end,
    super.key,
  });

  final Money change;
  final int changeBps;
  final ChangeTextFormat format;
  final TextStyle? style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final baseStyle = style ?? context.appTextTheme.labelSmall ?? AppTypography.labelSm;

    final Color directionColor;
    if (change.isPositive || (change.isZero && changeBps > 0)) {
      directionColor = colors.gain;
    } else if (change.isNegative || (change.isZero && changeBps < 0)) {
      directionColor = colors.loss;
    } else {
      directionColor = colors.textSecondary;
    }

    final String label = switch (format) {
      ChangeTextFormat.quoteChange =>
        InrFormatter.formatChangeWithBps(change, changeBps),
      ChangeTextFormat.percentOnly => InrFormatter.formatBpsWithArrow(changeBps),
      ChangeTextFormat.currencyPnl =>
        InrFormatter.formatPnlWithBps(change, changeBps),
    };

    return Text(
      label,
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.tabular(baseStyle).copyWith(color: directionColor),
    );
  }
}
