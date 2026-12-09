import 'package:flutter/material.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/app/theme/app_typography.dart';
import 'package:trading_app/feed/feed_config.dart';
import 'package:trading_app/feed/price_repository.dart';

/// Opens the modal bottom sheet for adjusting mock feed tick rate and pause state.
Future<void> showFeedDebugSheet(
  BuildContext context, {
  required PriceRepository priceRepository,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (context) => FeedDebugSheet(priceRepository: priceRepository),
  );
}

/// Debug sheet exposing feed tick-rate presets (1/2/5/10/50 per stock) and pause control.
class FeedDebugSheet extends StatelessWidget {
  const FeedDebugSheet({required this.priceRepository, super.key});

  final PriceRepository priceRepository;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;
    final stockCount = priceRepository.stocks.length;

    return SafeArea(
      top: false,
      child: ValueListenableBuilder<FeedConfig>(
        valueListenable: priceRepository.config,
        builder: (context, config, _) {
          final totalRate = config.ticksPerSecondPerStock * stockCount;
          final statusText = config.paused
              ? 'Paused · $stockCount stocks'
              : '$totalRate ticks/sec total · $stockCount stocks';

          return Column(
            mainAxisSize: MainAxisSize.min,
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
                          Text('Feed tick rate', style: textTheme.headlineMedium),
                          const SizedBox(height: 2),
                          Text(
                            statusText,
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
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Ticks per second (per stock)',
                      style: textTheme.labelSmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final preset in FeedConfig.presets)
                          _RatePresetChip(
                            rate: preset,
                            selected: config.ticksPerSecondPerStock == preset,
                            onTap: () => priceRepository
                                .setTicksPerSecondPerStock(preset),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    OutlinedButton.icon(
                      onPressed: config.paused
                          ? priceRepository.resume
                          : priceRepository.pause,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(AppSpacing.tapTarget),
                        backgroundColor: colors.surfaceElevated,
                        foregroundColor: colors.onSurface,
                        side: BorderSide(color: colors.divider),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      icon: Icon(
                        config.paused ? Icons.play_arrow : Icons.pause,
                        size: 18,
                      ),
                      label: Text(
                        config.paused ? 'Resume feed' : 'Pause feed',
                        style: textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RatePresetChip extends StatelessWidget {
  const _RatePresetChip({
    required this.rate,
    required this.selected,
    required this.onTap,
  });

  final int rate;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;
    final bgColor = selected ? colors.primary : colors.surfaceElevated;
    final fgColor = selected ? colors.onPrimary : colors.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: '$rate ticks per second per stock',
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(
            color: selected ? colors.primary : colors.divider,
            width: 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSpacing.tapTarget,
              minHeight: AppSpacing.tapTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Center(
                widthFactor: 1,
                child: Text(
                  '$rate/s',
                  style: AppTypography.tabular(
                    textTheme.labelLarge ?? AppTypography.labelMd,
                  ).copyWith(color: fgColor),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
