import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/app/theme/app_typography.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/format/inr_formatter.dart';
import 'package:trading_app/core/widgets/change_text.dart';
import 'package:trading_app/core/widgets/price_text.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/feed/quote.dart';

/// Dense holding row listening only to its own symbol's [Quote] for live P&L updates.
class HoldingRow extends StatelessWidget {
  const HoldingRow({
    required this.holding,
    required this.quoteListenable,
    this.onTap,
    super.key,
  });

  final Holding holding;
  final ValueListenable<Quote> quoteListenable;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.appTextTheme;
    final avgText = InrFormatter.format(holding.averageCost);

    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.tapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: ValueListenableBuilder<Quote>(
              valueListenable: quoteListenable,
              builder: (context, quote, _) {
                final ltp = quote.ltp;
                final currentValue = holding.currentValue(ltp);
                final pnl = holding.pnl(ltp);
                final pnlBps = holding.pnlBps(ltp);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  holding.symbol,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodyLarge,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                '${holding.qty} qty',
                                style: AppTypography.tabular(
                                  textTheme.labelSmall ?? AppTypography.labelSm,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        PriceText(price: currentValue),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'Avg $avgText · LTP ${InrFormatter.format(ltp)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.tabular(
                              textTheme.labelSmall ?? AppTypography.labelSm,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: ChangeText(
                            change: pnl,
                            changeBps: pnlBps,
                            format: ChangeTextFormat.currencyPnl,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
