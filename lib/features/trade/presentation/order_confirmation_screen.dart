import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trading_app/app/router.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/app/theme/app_typography.dart';
import 'package:trading_app/core/format/inr_formatter.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';

/// Arguments passed to [OrderConfirmationScreen] after a trade persists.
class OrderConfirmationArgs {
  const OrderConfirmationArgs({
    required this.order,
    required this.updatedBalance,
  });

  final Order order;
  final Money updatedBalance;
}

/// Receipt screen confirming an executed simulated NSE market order.
class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({
    required this.args,
    this.onDone,
    super.key,
  });

  final OrderConfirmationArgs args;
  final VoidCallback? onDone;

  static final DateFormat _timeFormat = DateFormat('HH:mm:ss');

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;
    final order = args.order;
    final isBuy = order.side == OrderSide.buy;
    final sideLabel = isBuy ? 'BUY' : 'SELL';
    final sideColor = isBuy ? colors.gain : colors.loss;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.xl,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: AppSpacing.tapTarget,
                          height: AppSpacing.tapTarget,
                          decoration: BoxDecoration(
                            color: colors.gainContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.check_circle,
                            color: colors.gain,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Order executed',
                        textAlign: TextAlign.center,
                        style: textTheme.headlineLarge,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'NSE Market Order · #${order.id}',
                        textAlign: TextAlign.center,
                        style: AppTypography.tabular(
                          textTheme.labelSmall ?? AppTypography.labelSm,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          border: Border.all(color: colors.divider, width: 1),
                        ),
                        child: Column(
                          children: [
                            _SummaryRow(
                              label: 'Side',
                              value: sideLabel,
                              valueStyle: textTheme.bodyLarge?.copyWith(
                                color: sideColor,
                              ),
                            ),
                            const Divider(height: 1, thickness: 1),
                            _SummaryRow(
                              label: 'Symbol',
                              value: '${order.symbol} (NSE)',
                            ),
                            const Divider(height: 1, thickness: 1),
                            _SummaryRow(
                              label: 'Quantity',
                              value: '${order.qty}',
                              tabular: true,
                            ),
                            const Divider(height: 1, thickness: 1),
                            _SummaryRow(
                              label: 'Price',
                              value: InrFormatter.format(order.price),
                              tabular: true,
                            ),
                            const Divider(height: 1, thickness: 1),
                            _SummaryRow(
                              label: 'Order value',
                              value: InrFormatter.format(order.value),
                              tabular: true,
                            ),
                            const Divider(height: 1, thickness: 1),
                            _SummaryRow(
                              label: 'Time',
                              value: _timeFormat.format(order.executedAt),
                              tabular: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          border: Border.all(color: colors.divider, width: 1),
                        ),
                        child: _SummaryRow(
                          label: 'Updated balance',
                          value: InrFormatter.format(args.updatedBalance),
                          tabular: true,
                          valueStyle: textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: SizedBox(
                width: double.infinity,
                height: AppSpacing.tapTarget,
                child: ElevatedButton(
                  onPressed: onDone ?? () => context.go(AppRoutes.holdings),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  child: Text(
                    'Done',
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueStyle,
    this.tabular = false,
  });

  final String label;
  final String value;
  final TextStyle? valueStyle;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;
    final baseValueStyle =
        valueStyle ?? textTheme.bodyLarge ?? AppTypography.bodyMdStrong;
    final resolvedValueStyle =
        tabular ? AppTypography.tabular(baseValueStyle) : baseValueStyle;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.tapTarget),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: resolvedValueStyle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
