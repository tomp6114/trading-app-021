part of 'holdings_bloc.dart';

/// Sort modes available on the Holdings screen.
enum HoldingsSortBy {
  pnlDesc('P&L'),
  symbolAsc('Symbol'),
  valueDesc('Value');

  const HoldingsSortBy(this.label);

  final String label;
}

/// Immutable state for [HoldingsBloc] holding persisted portfolio data and sort choice.
class HoldingsState extends Equatable {
  const HoldingsState({
    required this.portfolio,
    this.sortBy = HoldingsSortBy.pnlDesc,
  });

  final PortfolioState portfolio;
  final HoldingsSortBy sortBy;

  List<Holding> get holdings => portfolio.holdings.values.toList(growable: false);
  List<Order> get orders => portfolio.orders;

  HoldingsState copyWith({
    PortfolioState? portfolio,
    HoldingsSortBy? sortBy,
  }) {
    return HoldingsState(
      portfolio: portfolio ?? this.portfolio,
      sortBy: sortBy ?? this.sortBy,
    );
  }

  @override
  List<Object?> get props => [portfolio, sortBy];
}
