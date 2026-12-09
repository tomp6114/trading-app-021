part of 'holdings_bloc.dart';

/// Base event for [HoldingsBloc].
sealed class HoldingsEvent extends Equatable {
  const HoldingsEvent();

  @override
  List<Object?> get props => const [];
}

/// Changes the active holdings sort criterion.
final class HoldingsSortChanged extends HoldingsEvent {
  const HoldingsSortChanged(this.sortBy);

  final HoldingsSortBy sortBy;

  @override
  List<Object?> get props => [sortBy];
}

final class _HoldingsPortfolioUpdated extends HoldingsEvent {
  const _HoldingsPortfolioUpdated(this.portfolio);

  final PortfolioState portfolio;

  @override
  List<Object?> get props => [portfolio];
}
