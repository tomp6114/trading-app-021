part of 'trade_bloc.dart';

/// Base event for [TradeBloc].
sealed class TradeEvent extends Equatable {
  const TradeEvent();

  @override
  List<Object?> get props => const [];
}

/// Switches the active order side between Buy and Sell.
final class TradeSideChanged extends TradeEvent {
  const TradeSideChanged(this.side);

  final OrderSide side;

  @override
  List<Object?> get props => [side];
}

/// Updates the raw quantity string typed by the user.
final class TradeQuantityChanged extends TradeEvent {
  const TradeQuantityChanged(this.rawQty);

  final String rawQty;

  @override
  List<Object?> get props => [rawQty];
}

/// Increments the ticket quantity by 1 (up to 10,000).
final class TradeIncrementRequested extends TradeEvent {
  const TradeIncrementRequested();
}

/// Decrements the ticket quantity by 1 (down to 1).
final class TradeDecrementRequested extends TradeEvent {
  const TradeDecrementRequested();
}

/// Requests order validation against latest price, execution, and persistence.
final class TradeSubmitted extends TradeEvent {
  const TradeSubmitted();
}

final class _TradePortfolioUpdated extends TradeEvent {
  const _TradePortfolioUpdated(this.portfolio);

  final PortfolioState portfolio;

  @override
  List<Object?> get props => [portfolio];
}
