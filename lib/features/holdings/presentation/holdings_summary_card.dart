import 'package:flutter/material.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/app/theme/app_typography.dart';
import 'package:trading_app/core/format/inr_formatter.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/percent.dart';
import 'package:trading_app/core/widgets/change_text.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/feed/price_repository.dart';

/// Displays total invested, current value, and live P&L synchronized with row quotes.
class HoldingsSummaryCard extends StatefulWidget {
  const HoldingsSummaryCard({
    required this.holdings,
    required this.priceRepository,
    super.key,
  });

  final List<Holding> holdings;
  final PriceRepository priceRepository;

  @override
  State<HoldingsSummaryCard> createState() => _HoldingsSummaryCardState();
}

class _HoldingsSummaryCardState extends State<HoldingsSummaryCard> {
  late Listenable _mergedListenables;

  @override
  void initState() {
    super.initState();
    _mergedListenables = _buildMergedListenable();
  }

  @override
  void didUpdateWidget(covariant HoldingsSummaryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.priceRepository != widget.priceRepository ||
        !_sameSymbols(oldWidget.holdings, widget.holdings)) {
      _mergedListenables = _buildMergedListenable();
    }
  }

  Listenable _buildMergedListenable() {
    if (widget.holdings.isEmpty) {
      return Listenable.merge(const []);
    }
    return Listenable.merge([
      for (final h in widget.holdings) widget.priceRepository.quoteOf(h.symbol),
    ]);
  }

  static bool _sameSymbols(List<Holding> a, List<Holding> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].symbol != b[i].symbol) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;

    return AnimatedBuilder(
      animation: _mergedListenables,
      builder: (context, _) {
        var investedPaise = 0;
        var currentPaise = 0;
        for (final holding in widget.holdings) {
          final ltp = widget.priceRepository.latest(holding.symbol).ltp;
          investedPaise += holding.invested.paise;
          currentPaise += holding.currentValue(ltp).paise;
        }
        final invested = Money(investedPaise);
        final currentValue = Money(currentPaise);
        final totalPnl = currentValue - invested;
        final totalPnlBps = pnlPercentBps(totalPnl, invested);

        return DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: colors.divider, width: 1),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _MetricColumn(
                        label: 'Invested',
                        value: InrFormatter.format(invested),
                        crossAxisAlignment: CrossAxisAlignment.start,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: _MetricColumn(
                        label: 'Current value',
                        value: InrFormatter.format(currentValue),
                        crossAxisAlignment: CrossAxisAlignment.end,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1, thickness: 1),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total P&L',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: ChangeText(
                        change: totalPnl,
                        changeBps: totalPnlBps,
                        format: ChangeTextFormat.currencyPnl,
                        style: textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.value,
    required this.crossAxisAlignment,
  });

  final String label;
  final String value;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.appTextTheme;

    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.tabular(
            textTheme.titleMedium ?? AppTypography.titleMd,
          ),
        ),
      ],
    );
  }
}
