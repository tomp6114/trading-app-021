import 'package:flutter/material.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_typography.dart';
import 'package:trading_app/core/format/inr_formatter.dart';
import 'package:trading_app/core/money/money.dart';

/// Displays an INR [Money] price formatted with tabular numerals.
class PriceText extends StatelessWidget {
  const PriceText({
    required this.price,
    this.style,
    this.color,
    this.textAlign = TextAlign.end,
    super.key,
  });

  final Money price;
  final TextStyle? style;
  final Color? color;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? context.appTextTheme.bodyLarge ?? AppTypography.bodyMdStrong;
    final resolvedColor = color ?? baseStyle.color ?? context.terminalColors.onBackground;

    return Text(
      InrFormatter.format(price),
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.tabular(baseStyle).copyWith(color: resolvedColor),
    );
  }
}
