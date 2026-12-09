import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/app/theme/app_typography.dart';
import 'package:trading_app/core/widgets/stock_quote_row.dart';
import 'package:trading_app/feed/feed_config.dart';
import 'package:trading_app/feed/price_repository.dart';

import 'feed_debug_sheet.dart';

/// Live NSE market quote list screen with per-row updates and debug tick-rate sheet.
class MarketScreen extends StatelessWidget {
  const MarketScreen({this.onSelectStock, super.key});

  final ValueChanged<String>? onSelectStock;

  @override
  Widget build(BuildContext context) {
    final priceRepository = context.read<PriceRepository>();
    final stocks = priceRepository.stocks;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        actions: [
          _FeedStatusButton(priceRepository: priceRepository),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        itemCount: stocks.length,
        separatorBuilder: (context, index) => const Divider(
          height: 1,
          thickness: 1,
        ),
        itemBuilder: (context, index) {
          final stock = stocks[index];
          return StockQuoteRow(
            key: ValueKey(stock.symbol),
            symbol: stock.symbol,
            exchange: stock.exchange,
            quoteListenable: priceRepository.quoteOf(stock.symbol),
            onTap: onSelectStock != null
                ? () => onSelectStock!(stock.symbol)
                : null,
          );
        },
      ),
    );
  }
}

class _FeedStatusButton extends StatelessWidget {
  const _FeedStatusButton({required this.priceRepository});

  final PriceRepository priceRepository;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;

    return ValueListenableBuilder<FeedConfig>(
      valueListenable: priceRepository.config,
      builder: (context, config, _) {
        final String statusLabel;
        if (config.paused) {
          statusLabel = 'NSE · PAUSED';
        } else if (config.ticksPerSecondPerStock ==
            FeedConfig.defaultTicksPerSecondPerStock) {
          statusLabel = 'NSE · LIVE';
        } else {
          statusLabel = 'NSE · ${config.ticksPerSecondPerStock}/s';
        }

        return Semantics(
          button: true,
          label: 'Feed tick rate settings',
          child: InkWell(
            onTap: () => showFeedDebugSheet(
              context,
              priceRepository: priceRepository,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.tapTarget),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      statusLabel,
                      style: AppTypography.tabular(
                        textTheme.labelSmall ?? AppTypography.labelSm,
                      ).copyWith(
                        color: config.paused
                            ? colors.loss
                            : colors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      Icons.tune,
                      size: 16,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
