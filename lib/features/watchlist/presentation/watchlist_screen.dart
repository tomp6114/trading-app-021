import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/app/theme/app_typography.dart';
import 'package:trading_app/core/widgets/stock_quote_row.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';
import 'package:trading_app/features/watchlist/presentation/add_stocks_sheet.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_dialogs.dart';
import 'package:trading_app/feed/price_repository.dart';
import 'package:trading_app/feed/stock_catalog.dart';

/// Multi-list NSE watchlist screen supporting create/rename/delete, reorder, and stock picking.
class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({this.onSelectStock, super.key});

  final ValueChanged<String>? onSelectStock;

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  late final WatchlistBloc _bloc = WatchlistBloc(
    repository: context.read<WatchlistRepository>(),
  );

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  Future<void> _createWatchlist(List<Watchlist> existingLists) async {
    final name = await showWatchlistNameDialog(
      context,
      title: 'New watchlist',
      confirmLabel: 'Create',
      existingLists: existingLists,
    );
    if (name != null && mounted) {
      _bloc.add(WatchlistCreated(name));
    }
  }

  Future<void> _renameWatchlist(
    Watchlist target,
    List<Watchlist> existingLists,
  ) async {
    final name = await showWatchlistNameDialog(
      context,
      title: 'Rename watchlist',
      confirmLabel: 'Save',
      existingLists: existingLists,
      initialValue: target.name,
      editingListId: target.id,
    );
    if (name != null && mounted) {
      _bloc.add(WatchlistRenamed(listId: target.id, newName: name));
    }
  }

  Future<void> _deleteWatchlist(Watchlist target) async {
    final confirmed = await showDeleteWatchlistDialog(
      context,
      listName: target.name,
    );
    if (confirmed && mounted) {
      _bloc.add(WatchlistDeleted(target.id));
    }
  }

  void _openPicker() {
    showAddStocksSheet(
      context,
      watchlistBloc: _bloc,
      priceRepository: context.read<PriceRepository>(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;
    final priceRepository = context.read<PriceRepository>();

    return BlocProvider<WatchlistBloc>.value(
      value: _bloc,
      child: BlocBuilder<WatchlistBloc, WatchlistState>(
        builder: (context, state) {
          final activeList = state.activeList;
          final totalCatalogCount = priceRepository.stocks.length;
          final canDelete = state.lists.length > 1;

          return Scaffold(
            appBar: AppBar(
              title: const Text('Watchlist'),
              actions: [
                Center(
                  child: Text(
                    '${activeList.symbols.length} / $totalCatalogCount',
                    style: AppTypography.tabular(
                      textTheme.labelSmall ?? AppTypography.labelSm,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Watchlist actions',
                  color: colors.surface,
                  icon: Icon(Icons.more_vert, color: colors.textSecondary),
                  onSelected: (action) {
                    if (action == 'rename') {
                      _renameWatchlist(activeList, state.lists);
                    } else if (action == 'delete' && canDelete) {
                      _deleteWatchlist(activeList);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem<String>(
                      value: 'rename',
                      child: Text('Rename watchlist'),
                    ),
                    PopupMenuItem<String>(
                      value: 'delete',
                      enabled: canDelete,
                      child: Text(
                        'Delete watchlist',
                        style: TextStyle(
                          color: canDelete ? colors.loss : colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _WatchlistChipBar(
                  lists: state.lists,
                  activeListId: activeList.id,
                  onSelect: (id) => _bloc.add(WatchlistSelected(id)),
                  onCreate: () => _createWatchlist(state.lists),
                  onLongPressList: (list) =>
                      _renameWatchlist(list, state.lists),
                ),
                Expanded(
                  child: activeList.symbols.isEmpty
                      ? _EmptyWatchlistState(onAddStocks: _openPicker)
                      : _WatchlistRowsView(
                          symbols: activeList.symbols,
                          priceRepository: priceRepository,
                          onReorder: (oldIndex, newIndex) => _bloc.add(
                            WatchlistReordered(
                              oldIndex: oldIndex,
                              newIndex: newIndex,
                            ),
                          ),
                          onRemove: (symbol) =>
                              _bloc.add(WatchlistStockRemoved(symbol)),
                          onTapSymbol: widget.onSelectStock,
                          onAddStocks: _openPicker,
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _WatchlistChipBar extends StatelessWidget {
  const _WatchlistChipBar({
    required this.lists,
    required this.activeListId,
    required this.onSelect,
    required this.onCreate,
    required this.onLongPressList,
  });

  final List<Watchlist> lists;
  final String activeListId;
  final ValueChanged<String> onSelect;
  final VoidCallback onCreate;
  final ValueChanged<Watchlist> onLongPressList;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(bottom: BorderSide(color: colors.divider, width: 1)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            for (final list in lists) ...[
              _WatchlistChip(
                label: list.name,
                selected: list.id == activeListId,
                onTap: () => onSelect(list.id),
                onLongPress: () => onLongPressList(list),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            _CreateWatchlistChip(onTap: onCreate),
          ],
        ),
      ),
    );
  }
}

class _WatchlistChip extends StatelessWidget {
  const _WatchlistChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;
    final bgColor = selected ? colors.primary : colors.surface;
    final fgColor = selected ? colors.onPrimary : colors.textSecondary;

    return Material(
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
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.tapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Center(
              child: Text(
                label,
                style: textTheme.labelLarge?.copyWith(color: fgColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CreateWatchlistChip extends StatelessWidget {
  const _CreateWatchlistChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;

    return Semantics(
      button: true,
      label: 'Create new watchlist',
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: colors.divider, width: 1),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSpacing.tapTarget,
              minHeight: AppSpacing.tapTarget,
            ),
            child: Icon(Icons.add, size: 20, color: colors.primary),
          ),
        ),
      ),
    );
  }
}

class _EmptyWatchlistState extends StatelessWidget {
  const _EmptyWatchlistState({required this.onAddStocks});

  final VoidCallback onAddStocks;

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
                Icons.bookmark_border,
                size: 28,
                color: colors.textSecondary,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'No stocks in this watchlist',
                textAlign: TextAlign.center,
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Add NSE equities to monitor live prices and place orders.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                height: AppSpacing.tapTarget,
                child: ElevatedButton.icon(
                  onPressed: onAddStocks,
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 20),
                  label: Text(
                    'Add stocks',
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

class _WatchlistRowsView extends StatelessWidget {
  const _WatchlistRowsView({
    required this.symbols,
    required this.priceRepository,
    required this.onReorder,
    required this.onRemove,
    required this.onTapSymbol,
    required this.onAddStocks,
  });

  final List<String> symbols;
  final PriceRepository priceRepository;
  final ReorderCallback onReorder;
  final ValueChanged<String> onRemove;
  final ValueChanged<String>? onTapSymbol;
  final VoidCallback onAddStocks;

  @override
  Widget build(BuildContext context) {
    final colors = context.terminalColors;
    final textTheme = context.appTextTheme;

    return Column(
      children: [
        Expanded(
          child: ReorderableListView.builder(
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            itemCount: symbols.length,
            onReorder: onReorder,
            proxyDecorator: (child, index, animation) {
              return Material(
                color: colors.surfaceElevated,
                elevation: 0,
                shape: Border(
                  top: BorderSide(color: colors.primary, width: 1),
                  bottom: BorderSide(color: colors.primary, width: 1),
                ),
                child: child,
              );
            },
            itemBuilder: (context, index) {
              final symbol = symbols[index];
              final exchange =
                  StockCatalog.bySymbol(symbol)?.exchange ?? 'NSE';

              return Dismissible(
                key: ValueKey(symbol),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => onRemove(symbol),
                background: Container(
                  color: colors.loss,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.delete, size: 18, color: colors.onLoss),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Remove',
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.onLoss,
                        ),
                      ),
                    ],
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: colors.divider, width: 1),
                    ),
                  ),
                  child: StockQuoteRow(
                    symbol: symbol,
                    exchange: exchange,
                    quoteListenable: priceRepository.quoteOf(symbol),
                    onTap: onTapSymbol != null
                        ? () => onTapSymbol!(symbol)
                        : null,
                    leading: ReorderableDragStartListener(
                      index: index,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        child: Icon(
                          Icons.drag_indicator,
                          size: 20,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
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
            child: OutlinedButton.icon(
              onPressed: onAddStocks,
              style: OutlinedButton.styleFrom(
                backgroundColor: colors.surface,
                foregroundColor: colors.primary,
                side: BorderSide(color: colors.divider, width: 1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              icon: const Icon(Icons.add, size: 20),
              label: Text(
                'Add stocks',
                style: textTheme.bodyLarge?.copyWith(color: colors.primary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
