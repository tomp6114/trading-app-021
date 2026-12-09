import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_state.dart';

part 'holdings_event.dart';
part 'holdings_state.dart';

/// Manages holdings sort preference and reacts to persisted portfolio updates.
class HoldingsBloc extends Bloc<HoldingsEvent, HoldingsState> {
  HoldingsBloc({required PortfolioRepository portfolioRepository})
      : _portfolioRepository = portfolioRepository,
        super(HoldingsState(portfolio: portfolioRepository.currentState)) {
    on<HoldingsSortChanged>(_onSortChanged);
    on<_HoldingsPortfolioUpdated>(_onPortfolioUpdated);

    _portfolioSub = _portfolioRepository.stateStream.listen(
      (portfolio) => add(_HoldingsPortfolioUpdated(portfolio)),
    );
  }

  final PortfolioRepository _portfolioRepository;
  late final StreamSubscription<PortfolioState> _portfolioSub;

  void _onSortChanged(
    HoldingsSortChanged event,
    Emitter<HoldingsState> emit,
  ) {
    if (state.sortBy == event.sortBy) {
      return;
    }
    emit(state.copyWith(sortBy: event.sortBy));
  }

  void _onPortfolioUpdated(
    _HoldingsPortfolioUpdated event,
    Emitter<HoldingsState> emit,
  ) {
    emit(state.copyWith(portfolio: event.portfolio));
  }

  @override
  Future<void> close() async {
    await _portfolioSub.cancel();
    return super.close();
  }
}
