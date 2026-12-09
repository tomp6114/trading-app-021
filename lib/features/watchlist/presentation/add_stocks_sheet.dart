import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/app/theme/app_typography.dart';
import 'package:trading_app/core/widgets/stock_quote_row.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';
import 'package:trading_app/feed/price_repository.dart';
import 'package:trading_app/feed/stock_catalog.dart';

/// Opens the modal stock picker sheet to add or remove NSE stocks on the active watchlist.
Future<void> showAddStocksSheet(
  BuildContext context, {
  required WatchlistBloc watchlistBloc,
  required PriceRepository priceRepository,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (context) => AddStocksSheet(
      watchlistBloc: watchlistBloc,
      priceRepository: priceRepository,
    ),
  );
}

/// Modal bottom sheet listing all 10 NSE stocks with live prices and membership checkboxes.
class AddStocksSheet extends StatefulWidget {
  const AddStocksSheet({
    required this.watchlistBloc,
    required this.priceRepository,
    super.key,
  });

  final WatchlistBloc watchlistBloc;
  final PriceRepository priceRepository;

  @override
  State<AddStocksSheet> createState() => _AddStocksSheetState();
}

class _AddStocksSheetState extends State<AddStocksSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;
    final trimmedQuery = _query.trim().toUpperCase();
    final filteredStocks = [
      for (final stock in widget.priceRepository.stocks)
        if (trimmedQuery.isEmpty ||
            stock.symbol.contains(trimmedQuery) ||
            stock.name.toUpperCase().contains(trimmedQuery))
          stock,
    ];

    return FractionallySizedBox(
      heightFactor: 0.88,
      child: SafeArea(
        top: false,
        child: BlocBuilder<WatchlistBloc, WatchlistState>(
          bloc: widget.watchlistBloc,
          builder: (context, state) {
            final activeList = state.activeList;
            return Column(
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
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Add stocks', style: textTheme.headlineMedium),
                            const SizedBox(height: 2),
                            Text(
                              '${activeList.name} · ${activeList.symbols.length} selected',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.tabular(
                                textTheme.labelSmall ?? AppTypography.labelSm,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          minimumSize: const Size(
                            AppSpacing.tapTarget,
                            AppSpacing.tapTarget,
                          ),
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        child: Text(
                          'Done',
                          style: textTheme.labelLarge?.copyWith(
                            color: colors.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, thickness: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    style: textTheme.bodyMedium,
                    decoration: InputDecoration(
                      hintText: 'Search NSE stocks',
                      hintStyle: textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        size: 20,
                        color: colors.textSecondary,
                      ),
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
                        borderSide: BorderSide(color: colors.divider, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: BorderSide(color: colors.primary, width: 1),
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1, thickness: 1),
                Expanded(
                  child: ColoredBox(
                    color: colors.background,
                    child: filteredStocks.isEmpty
                        ? Center(
                            child: Text(
                              'No matching stocks',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          )
                        : _PickerStockList(
                            stocks: filteredStocks,
                            activeSymbols: activeList.symbols,
                            priceRepository: widget.priceRepository,
                            onToggle: (symbol) => widget.watchlistBloc.add(
                              WatchlistStockToggled(symbol),
                            ),
                          ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PickerStockList extends StatelessWidget {
  const _PickerStockList({
    required this.stocks,
    required this.activeSymbols,
    required this.priceRepository,
    required this.onToggle,
  });

  final List<StockInfo> stocks;
  final List<String> activeSymbols;
  final PriceRepository priceRepository;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      itemCount: stocks.length,
      separatorBuilder: (context, index) =>
          const Divider(height: 1, thickness: 1),
      itemBuilder: (context, index) {
        final stock = stocks[index];
        final isAdded = activeSymbols.contains(stock.symbol);
        return StockQuoteRow(
          key: ValueKey('picker-${stock.symbol}'),
          symbol: stock.symbol,
          exchange: stock.exchange,
          quoteListenable: priceRepository.quoteOf(stock.symbol),
          showChangeAmount: false,
          onTap: () => onToggle(stock.symbol),
          trailing: Icon(
            isAdded ? Icons.check_box : Icons.check_box_outline_blank,
            color: isAdded ? colors.primary : colors.textSecondary,
          ),
        );
      },
    );
  }
}
