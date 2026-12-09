import 'package:flutter/material.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_tokens.dart';

/// Live NSE market quote list screen.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: Center(
              child: Text('NSE · LIVE', style: textTheme.labelSmall),
            ),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Text(
            'Live market feed initializes in Phase P2.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
        ),
      ),
    );
  }
}
