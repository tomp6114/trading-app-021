import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/feed/quote.dart';

import 'change_text.dart';
import 'price_text.dart';

/// Dense two-line equity row listening only to its own symbol's [Quote] with tick flash.
class StockQuoteRow extends StatefulWidget {
  const StockQuoteRow({
    required this.symbol,
    required this.quoteListenable,
    this.exchange = 'NSE',
    this.onTap,
    this.leading,
    this.trailing,
    this.showFlash = true,
    this.showChangeAmount = true,
    super.key,
  });

  final String symbol;
  final ValueListenable<Quote> quoteListenable;
  final String exchange;
  final VoidCallback? onTap;
  final Widget? leading;
  final Widget? trailing;
  final bool showFlash;
  final bool showChangeAmount;

  @override
  State<StockQuoteRow> createState() => _StockQuoteRowState();
}

class _StockQuoteRowState extends State<StockQuoteRow>
    with SingleTickerProviderStateMixin {
  late Quote _quote;
  late final AnimationController _flashController;
  late final CurvedAnimation _flashCurve;
  int _flashDirection = 0;

  @override
  void initState() {
    super.initState();
    _quote = widget.quoteListenable.value;
    _flashController = AnimationController(
      duration: AppDurations.tickFlash,
      vsync: this,
    );
    _flashCurve = CurvedAnimation(
      parent: _flashController,
      curve: Curves.easeOut,
    );
    widget.quoteListenable.addListener(_onQuoteChanged);
  }

  @override
  void didUpdateWidget(covariant StockQuoteRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quoteListenable != widget.quoteListenable) {
      oldWidget.quoteListenable.removeListener(_onQuoteChanged);
      widget.quoteListenable.addListener(_onQuoteChanged);
      _quote = widget.quoteListenable.value;
      _flashDirection = 0;
      _flashController.reset();
    }
  }

  void _onQuoteChanged() {
    final next = widget.quoteListenable.value;
    final prevLtp = _quote.ltp;
    _quote = next;
    if (next.ltp != prevLtp) {
      _flashDirection = next.ltp > prevLtp ? 1 : -1;
      if (widget.showFlash) {
        _flashController.forward(from: 0);
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    widget.quoteListenable.removeListener(_onQuoteChanged);
    _flashCurve.dispose();
    _flashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _flashCurve,
        builder: (context, child) {
          final isFlashing = _flashDirection != 0 && _flashController.isAnimating;
          final t = isFlashing ? _flashCurve.value : 1.0;

          final Color? bgFlashColor = switch (_flashDirection) {
            1 => Color.lerp(colors.gainContainer, Colors.transparent, t),
            -1 => Color.lerp(colors.lossContainer, Colors.transparent, t),
            _ => Colors.transparent,
          };

          final Color? ltpColor = switch (_flashDirection) {
            1 when isFlashing => Color.lerp(
              colors.onGainContainer,
              colors.onBackground,
              t,
            ),
            -1 when isFlashing => Color.lerp(
              colors.onLossContainer,
              colors.onBackground,
              t,
            ),
            _ => colors.onBackground,
          };

          return Material(
            color: bgFlashColor ?? Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              child: ConstrainedBox(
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
                      if (widget.leading != null) ...[
                        widget.leading!,
                        const SizedBox(width: AppSpacing.md),
                      ],
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.symbol,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.exchange,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            PriceText(price: _quote.ltp, color: ltpColor),
                            const SizedBox(height: 2),
                            ChangeText(
                              change: _quote.change,
                              changeBps: _quote.changeBps,
                              format: widget.showChangeAmount
                                  ? ChangeTextFormat.quoteChange
                                  : ChangeTextFormat.percentOnly,
                            ),
                          ],
                        ),
                      ),
                      if (widget.trailing != null) ...[
                        const SizedBox(width: AppSpacing.md),
                        widget.trailing!,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
