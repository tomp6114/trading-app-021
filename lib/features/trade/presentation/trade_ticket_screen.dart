import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app/app/router.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/app/theme/app_typography.dart';
import 'package:trading_app/core/format/inr_formatter.dart';
import 'package:trading_app/core/widgets/change_text.dart';
import 'package:trading_app/core/widgets/price_text.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/trade/presentation/bloc/trade_bloc.dart';
import 'package:trading_app/features/trade/presentation/order_confirmation_screen.dart';
import 'package:trading_app/feed/price_repository.dart';
import 'package:trading_app/feed/quote.dart';
import 'package:trading_app/feed/stock_catalog.dart';

/// Buy/Sell market order ticket pre-filled for a single NSE equity symbol.
class TradeTicketScreen extends StatefulWidget {
  const TradeTicketScreen({
    required this.symbol,
    this.initialSide = OrderSide.buy,
    this.onOrderExecuted,
    super.key,
  });

  final String symbol;
  final OrderSide initialSide;
  final ValueChanged<OrderConfirmationArgs>? onOrderExecuted;

  @override
  State<TradeTicketScreen> createState() => _TradeTicketScreenState();
}

class _TradeTicketScreenState extends State<TradeTicketScreen> {
  late final TextEditingController _qtyController;
  late final TradeBloc _tradeBloc;

  @override
  void initState() {
    super.initState();
    _qtyController = TextEditingController(text: '1');
    _tradeBloc = TradeBloc(
      symbol: widget.symbol,
      initialSide: widget.initialSide,
      priceRepository: context.read<PriceRepository>(),
      portfolioRepository: context.read<PortfolioRepository>(),
    );
  }

  @override
  void dispose() {
    _tradeBloc.close();
    _qtyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final priceRepository = context.read<PriceRepository>();
    final stock = StockCatalog.bySymbol(widget.symbol);
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;

    if (stock == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order ticket')),
        body: Center(
          child: Text(
            'Unknown symbol ${widget.symbol}',
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
        ),
      );
    }

    final quoteListenable = priceRepository.quoteOf(widget.symbol);

    return BlocProvider<TradeBloc>.value(
      value: _tradeBloc,
      child: MultiBlocListener(
        listeners: [
          BlocListener<TradeBloc, TradeState>(
            listenWhen: (prev, curr) => prev.rawQty != curr.rawQty,
            listener: (context, state) {
              if (_qtyController.text != state.rawQty) {
                _qtyController.value = TextEditingValue(
                  text: state.rawQty,
                  selection: TextSelection.collapsed(
                    offset: state.rawQty.length,
                  ),
                );
              }
            },
          ),
          BlocListener<TradeBloc, TradeState>(
            listenWhen: (prev, curr) =>
                prev.executedOrder == null && curr.executedOrder != null,
            listener: (context, state) {
              final args = OrderConfirmationArgs(
                order: state.executedOrder!,
                updatedBalance: state.updatedBalance!,
              );
              if (widget.onOrderExecuted != null) {
                widget.onOrderExecuted!(args);
              } else {
                context.pushReplacement(AppRoutes.tradeConfirmation, extra: args);
              }
            },
          ),
        ],
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                _TicketHeader(
                  symbol: stock.symbol,
                  exchange: stock.exchange,
                  quoteListenable: quoteListenable,
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: BlocBuilder<TradeBloc, TradeState>(
                    builder: (context, state) {
                      return ValueListenableBuilder<Quote>(
                        valueListenable: quoteListenable,
                        builder: (context, quote, _) {
                          final validation = state.validateAt(quote.ltp);
                          final errorText =
                              validation.errorMessage ?? state.inlineError;
                          final isBuy = state.side == OrderSide.buy;
                          final canSubmit =
                              validation.isValid && !state.isSubmitting;

                          return Column(
                            children: [
                              Expanded(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.all(AppSpacing.lg),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _SideSegmentedControl(
                                        selected: state.side,
                                        onSelected: (side) => _tradeBloc.add(
                                          TradeSideChanged(side),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.xl),
                                      _QuantitySection(
                                        controller: _qtyController,
                                        errorText: errorText,
                                        onChanged: (value) => _tradeBloc.add(
                                          TradeQuantityChanged(value),
                                        ),
                                        onDecrement: () => _tradeBloc.add(
                                          const TradeDecrementRequested(),
                                        ),
                                        onIncrement: () => _tradeBloc.add(
                                          const TradeIncrementRequested(),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.xl),
                                      _CalculationCard(
                                        side: state.side,
                                        orderValueText: validation.orderValue !=
                                                null
                                            ? InrFormatter.format(
                                                validation.orderValue!,
                                              )
                                            : '—',
                                        availableBalanceText:
                                            InrFormatter.format(
                                          state.portfolio.wallet.balance,
                                        ),
                                        heldQty: state.portfolio
                                            .heldQty(widget.symbol),
                                      ),
                                      if (state.submissionError != null) ...[
                                        const SizedBox(height: AppSpacing.md),
                                        _SubmissionErrorBanner(
                                          message: state.submissionError!,
                                        ),
                                      ],
                                    ],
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
                                child: _SubmitOrderButton(
                                  symbol: widget.symbol,
                                  isBuy: isBuy,
                                  enabled: canSubmit,
                                  isSubmitting: state.isSubmitting,
                                  onPressed: canSubmit
                                      ? () => _tradeBloc
                                          .add(const TradeSubmitted())
                                      : null,
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TicketHeader extends StatelessWidget {
  const _TicketHeader({
    required this.symbol,
    required this.exchange,
    required this.quoteListenable,
    required this.onBack,
  });

  final String symbol;
  final String exchange;
  final ValueListenable<Quote> quoteListenable;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(
          bottom: BorderSide(color: colors.divider, width: 1),
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.tapTarget),
        child: Padding(
          padding: const EdgeInsets.only(
            right: AppSpacing.lg,
            top: AppSpacing.xs,
            bottom: AppSpacing.xs,
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: onBack,
                tooltip: 'Back',
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.tapTarget,
                  minHeight: AppSpacing.tapTarget,
                ),
                icon: Icon(Icons.arrow_back, color: colors.onBackground),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      symbol,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                    Text(
                      exchange,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: ValueListenableBuilder<Quote>(
                  valueListenable: quoteListenable,
                  builder: (context, quote, _) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        PriceText(price: quote.ltp),
                        ChangeText(
                          change: quote.change,
                          changeBps: quote.changeBps,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideSegmentedControl extends StatelessWidget {
  const _SideSegmentedControl({
    required this.selected,
    required this.onSelected,
  });

  final OrderSide selected;
  final ValueChanged<OrderSide> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.divider, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: Row(
          children: [
            Expanded(
              child: _SideTabButton(
                label: 'Buy',
                selected: selected == OrderSide.buy,
                activeBackground: colors.gain,
                activeForeground: colors.onGain,
                onTap: () => onSelected(OrderSide.buy),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: _SideTabButton(
                label: 'Sell',
                selected: selected == OrderSide.sell,
                activeBackground: colors.loss,
                activeForeground: colors.onLoss,
                onTap: () => onSelected(OrderSide.sell),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SideTabButton extends StatelessWidget {
  const _SideTabButton({
    required this.label,
    required this.selected,
    required this.activeBackground,
    required this.activeForeground,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeBackground;
  final Color activeForeground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? activeBackground : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.tapTarget),
            child: Center(
              child: Text(
                label,
                style: textTheme.bodyLarge?.copyWith(
                  color: selected ? activeForeground : colors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuantitySection extends StatelessWidget {
  const _QuantitySection({
    required this.controller,
    required this.errorText,
    required this.onChanged,
    required this.onDecrement,
    required this.onIncrement,
  });

  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String> onChanged;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;
    final hasError = errorText != null;
    final borderColor = hasError ? colors.loss : colors.divider;
    final focusedColor = hasError ? colors.loss : colors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Quantity', style: textTheme.labelSmall),
            Text('Market order · NSE', style: textTheme.labelSmall),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            _StepperButton(
              icon: Icons.remove,
              tooltip: 'Decrease quantity',
              onTap: onDecrement,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: AppTypography.tabular(
                  textTheme.titleMedium ?? AppTypography.titleMd,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: colors.surfaceElevated,
                  constraints: const BoxConstraints(
                    minHeight: AppSpacing.tapTarget,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(color: borderColor, width: 1),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(color: focusedColor, width: 1.5),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            _StepperButton(
              icon: Icons.add,
              tooltip: 'Increase quantity',
              onTap: onIncrement,
            ),
          ],
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(Icons.error, size: 16, color: colors.loss),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  errorText!,
                  style: textTheme.labelSmall?.copyWith(color: colors.loss),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: colors.divider, width: 1),
      ),
      child: IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        constraints: const BoxConstraints(
          minWidth: AppSpacing.tapTarget,
          minHeight: AppSpacing.tapTarget,
        ),
        icon: Icon(icon, size: 20, color: colors.onSurface),
      ),
    );
  }
}

class _CalculationCard extends StatelessWidget {
  const _CalculationCard({
    required this.side,
    required this.orderValueText,
    required this.availableBalanceText,
    required this.heldQty,
  });

  final OrderSide side;
  final String orderValueText;
  final String availableBalanceText;
  final int heldQty;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.divider, width: 1),
      ),
      child: Column(
        children: [
          _InfoRow(label: 'Order value', value: orderValueText),
          if (side == OrderSide.sell) ...[
            const Divider(height: 1, thickness: 1),
            _InfoRow(label: 'Held shares', value: '$heldQty'),
          ],
          const Divider(height: 1, thickness: 1),
          _InfoRow(label: 'Available balance', value: availableBalanceText),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;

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
                style: AppTypography.tabular(
                  textTheme.bodyLarge ?? AppTypography.bodyMdStrong,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubmissionErrorBanner extends StatelessWidget {
  const _SubmissionErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.lossContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.loss, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Text(
          message,
          style: textTheme.labelSmall?.copyWith(color: colors.onLossContainer),
        ),
      ),
    );
  }
}

class _SubmitOrderButton extends StatelessWidget {
  const _SubmitOrderButton({
    required this.symbol,
    required this.isBuy,
    required this.enabled,
    required this.isSubmitting,
    required this.onPressed,
  });

  final String symbol;
  final bool isBuy;
  final bool enabled;
  final bool isSubmitting;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;
    final activeBg = isBuy ? colors.gain : colors.loss;
    final activeFg = isBuy ? colors.onGain : colors.onLoss;
    final label = '${isBuy ? 'Buy' : 'Sell'} $symbol';

    return SizedBox(
      width: double.infinity,
      height: AppSpacing.tapTarget,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: activeBg,
          foregroundColor: activeFg,
          disabledBackgroundColor: colors.surfaceElevated,
          disabledForegroundColor: colors.textSecondary,
          side: enabled ? null : BorderSide(color: colors.divider, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
        child: isSubmitting
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.textSecondary,
                ),
              )
            : Text(
                label,
                style: textTheme.titleMedium?.copyWith(
                  color: enabled ? activeFg : colors.textSecondary,
                ),
              ),
      ),
    );
  }
}
