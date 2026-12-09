import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/app/theme/app_typography.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_bloc.dart';
import 'package:trading_app/features/holdings/presentation/holding_row.dart';
import 'package:trading_app/features/holdings/presentation/holdings_sort.dart';
import 'package:trading_app/features/holdings/presentation/holdings_summary_card.dart';
import 'package:trading_app/features/holdings/presentation/orders_sheet.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/feed/price_repository.dart';

/// Portfolio holdings screen with live per-row P&L, synchronized summary, and throttled sorting.
class HoldingsScreen extends StatefulWidget {
  const HoldingsScreen({
    this.onSelectStock,
    this.onExploreMarket,
    super.key,
  });

  final ValueChanged<String>? onSelectStock;
  final VoidCallback? onExploreMarket;

  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  late final PriceRepository _priceRepository = context.read<PriceRepository>();
  late final HoldingsBloc _bloc = HoldingsBloc(
    portfolioRepository: context.read<PortfolioRepository>(),
  );
  late final ThrottledHoldingsOrderController _sortController =
      ThrottledHoldingsOrderController(priceRepository: _priceRepository);

  @override
  void initState() {
    super.initState();
    _sortController.configure(
      holdings: _bloc.state.holdings,
      sortBy: _bloc.state.sortBy,
    );
  }

  @override
  void dispose() {
    _sortController.dispose();
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;

    return BlocProvider<HoldingsBloc>.value(
      value: _bloc,
      child: BlocListener<HoldingsBloc, HoldingsState>(
        listener: (context, state) {
          _sortController.configure(
            holdings: state.holdings,
            sortBy: state.sortBy,
          );
        },
        child: BlocBuilder<HoldingsBloc, HoldingsState>(
          builder: (context, state) {
            final holdingsCount = state.holdings.length;
            final countLabel =
                '$holdingsCount stock${holdingsCount == 1 ? '' : 's'}';

            return Scaffold(
              appBar: AppBar(
                title: const Text('Holdings'),
                actions: [
                  Center(
                    child: Text(
                      countLabel,
                      style: AppTypography.tabular(
                        textTheme.labelSmall ?? AppTypography.labelSm,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => showOrdersSheet(
                      context,
                      orders: state.orders,
                    ),
                    tooltip: 'Recent orders',
                    constraints: const BoxConstraints(
                      minWidth: AppSpacing.tapTarget,
                      minHeight: AppSpacing.tapTarget,
                    ),
                    icon: Icon(
                      Icons.receipt_long_outlined,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: HoldingsSummaryCard(
                      holdings: state.holdings,
                      priceRepository: _priceRepository,
                    ),
                  ),
                  if (state.holdings.isEmpty)
                    Expanded(
                      child: _EmptyHoldingsState(
                        onExploreMarket: widget.onExploreMarket,
                      ),
                    )
                  else ...[
                    _SortChipsBar(
                      selected: state.sortBy,
                      onSelected: (sortBy) =>
                          _bloc.add(HoldingsSortChanged(sortBy)),
                    ),
                    Expanded(
                      child: AnimatedBuilder(
                        animation: _sortController,
                        builder: (context, _) {
                          final orderedSymbols = _sortController.orderedSymbols;
                          return ListView.separated(
                            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                            itemCount: orderedSymbols.length,
                            separatorBuilder: (context, index) =>
                                const Divider(height: 1, thickness: 1),
                            itemBuilder: (context, index) {
                              final symbol = orderedSymbols[index];
                              final holding = state.portfolio.holdingOf(symbol);
                              if (holding == null) {
                                return const SizedBox.shrink();
                              }
                              return HoldingRow(
                                key: ValueKey(symbol),
                                holding: holding,
                                quoteListenable:
                                    _priceRepository.quoteOf(symbol),
                                onTap: widget.onSelectStock != null
                                    ? () => widget.onSelectStock!(symbol)
                                    : null,
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SortChipsBar extends StatelessWidget {
  const _SortChipsBar({
    required this.selected,
    required this.onSelected,
  });

  final HoldingsSortBy selected;
  final ValueChanged<HoldingsSortBy> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.divider, width: 1),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            Text('Sort:', style: textTheme.labelSmall),
            const SizedBox(width: AppSpacing.sm),
            for (final option in HoldingsSortBy.values) ...[
              _SortChip(
                label: option.label,
                selected: selected == option,
                onTap: () => onSelected(option),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
          ],
        ),
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.primary : colors.surface,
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
            constraints: const BoxConstraints(minHeight: AppSpacing.tapTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Center(
                child: Text(
                  label,
                  style: textTheme.labelLarge?.copyWith(
                    color: selected ? colors.onPrimary : colors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyHoldingsState extends StatelessWidget {
  const _EmptyHoldingsState({this.onExploreMarket});

  final VoidCallback? onExploreMarket;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.xl,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.account_balance_wallet,
                size: 28,
                color: colors.textSecondary,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'No holdings yet',
                textAlign: TextAlign.center,
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Executed buy orders will appear in your NSE equity holdings.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                height: AppSpacing.tapTarget,
                child: ElevatedButton(
                  onPressed: onExploreMarket,
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  child: Text(
                    'Explore Market',
                    style: textTheme.bodyLarge?.copyWith(color: colors.onPrimary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
