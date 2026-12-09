import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/app/theme/app_typography.dart';
import 'package:trading_app/core/format/inr_formatter.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';

/// Opens a compact modal bottom sheet listing executed orders newest-first.
Future<void> showOrdersSheet(
  BuildContext context, {
  required List<Order> orders,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (context) => OrdersSheet(orders: orders),
  );
}

/// Compact executed orders history sheet accessible from the Holdings header.
class OrdersSheet extends StatelessWidget {
  const OrdersSheet({required this.orders, super.key});

  final List<Order> orders;

  static final DateFormat _timeFormat = DateFormat('HH:mm:ss');

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;
    final reversed = orders.reversed.toList(growable: false);

    return FractionallySizedBox(
      heightFactor: 0.72,
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.sm,
                bottom: AppSpacing.xs,
              ),
              child: Center(
                child: Container(
                  width: AppSpacing.xl,
                  height: AppSpacing.xs,
                  decoration: BoxDecoration(
                    color: colors.divider,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.sm,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Recent orders', style: textTheme.headlineMedium),
                        const SizedBox(height: 2),
                        Text(
                          '${reversed.length} order${reversed.length == 1 ? '' : 's'}',
                          style: AppTypography.tabular(
                            textTheme.labelSmall ?? AppTypography.labelSm,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Close',
                    constraints: const BoxConstraints(
                      minWidth: AppSpacing.tapTarget,
                      minHeight: AppSpacing.tapTarget,
                    ),
                    icon: Icon(Icons.close, color: colors.onSurface),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1),
            Expanded(
              child: ColoredBox(
                color: colors.background,
                child: reversed.isEmpty
                    ? Center(
                        child: Text(
                          'No executed orders yet',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                        itemCount: reversed.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1, thickness: 1),
                        itemBuilder: (context, index) {
                          final order = reversed[index];
                          final isBuy = order.side == OrderSide.buy;
                          final sideColor = isBuy ? colors.gain : colors.loss;

                          return ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: AppSpacing.tapTarget,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                                vertical: AppSpacing.md,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              isBuy ? 'BUY' : 'SELL',
                                              style: textTheme.labelSmall
                                                  ?.copyWith(color: sideColor),
                                            ),
                                            const SizedBox(width: AppSpacing.sm),
                                            Flexible(
                                              child: Text(
                                                order.symbol,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: textTheme.bodyLarge,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${order.qty} qty · ${_timeFormat.format(order.executedAt)}',
                                          style: AppTypography.tabular(
                                            textTheme.labelSmall ??
                                                AppTypography.labelSm,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        InrFormatter.format(order.value),
                                        style: AppTypography.tabular(
                                          textTheme.bodyLarge ??
                                              AppTypography.bodyMdStrong,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '@ ${InrFormatter.format(order.price)}',
                                        style: AppTypography.tabular(
                                          textTheme.labelSmall ??
                                              AppTypography.labelSm,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
