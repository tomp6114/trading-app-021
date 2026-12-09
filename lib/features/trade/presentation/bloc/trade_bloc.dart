import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/order_executor.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_state.dart';
import 'package:trading_app/features/trade/validation/ticket_validator.dart';
import 'package:trading_app/feed/price_repository.dart';

part 'trade_event.dart';
part 'trade_state.dart';

/// Clock callback allowing deterministic order timestamps in tests.
typedef Clock = DateTime Function();

/// Manages Buy/Sell ticket input, live-price re-validation on submit, and order persistence.
class TradeBloc extends Bloc<TradeEvent, TradeState> {
  TradeBloc({
    required String symbol,
    required PriceRepository priceRepository,
    required PortfolioRepository portfolioRepository,
    OrderSide initialSide = OrderSide.buy,
    String initialQty = '1',
    Clock? clock,
  })  : _priceRepository = priceRepository,
        _portfolioRepository = portfolioRepository,
        _clock = clock ?? DateTime.now,
        super(
          TradeState(
            symbol: symbol,
            side: initialSide,
            rawQty: initialQty,
            portfolio: portfolioRepository.currentState,
            inlineError: TicketValidator.validate(
              rawQty: initialQty,
              side: initialSide,
              symbol: symbol,
              ltp: priceRepository.latest(symbol).ltp,
              portfolio: portfolioRepository.currentState,
            ).errorMessage,
          ),
        ) {
    on<TradeSideChanged>(_onSideChanged);
    on<TradeQuantityChanged>(_onQuantityChanged);
    on<TradeIncrementRequested>(_onIncrementRequested);
    on<TradeDecrementRequested>(_onDecrementRequested);
    on<TradeSubmitted>(_onSubmitted);
    on<_TradePortfolioUpdated>(_onPortfolioUpdated);

    _portfolioSub = _portfolioRepository.stateStream.listen(
      (portfolio) => add(_TradePortfolioUpdated(portfolio)),
    );
  }

  final PriceRepository _priceRepository;
  final PortfolioRepository _portfolioRepository;
  final Clock _clock;
  late final StreamSubscription<PortfolioState> _portfolioSub;

  void _onSideChanged(TradeSideChanged event, Emitter<TradeState> emit) {
    final ltp = _priceRepository.latest(state.symbol).ltp;
    final validation = TicketValidator.validate(
      rawQty: state.rawQty,
      side: event.side,
      symbol: state.symbol,
      ltp: ltp,
      portfolio: state.portfolio,
    );
    emit(
      state.copyWith(
        side: event.side,
        inlineError: validation.errorMessage,
        clearInlineError: validation.errorMessage == null,
        clearSubmissionError: true,
      ),
    );
  }

  void _onQuantityChanged(
    TradeQuantityChanged event,
    Emitter<TradeState> emit,
  ) {
    final ltp = _priceRepository.latest(state.symbol).ltp;
    final validation = TicketValidator.validate(
      rawQty: event.rawQty,
      side: state.side,
      symbol: state.symbol,
      ltp: ltp,
      portfolio: state.portfolio,
    );
    emit(
      state.copyWith(
        rawQty: event.rawQty,
        inlineError: validation.errorMessage,
        clearInlineError: validation.errorMessage == null,
        clearSubmissionError: true,
      ),
    );
  }

  void _onIncrementRequested(
    TradeIncrementRequested event,
    Emitter<TradeState> emit,
  ) {
    final current = int.tryParse(state.rawQty.trim());
    final nextQty = current == null || current < 1
        ? 1
        : (current + 1).clamp(1, OrderExecutor.maxOrderQuantity);
    _emitUpdatedQty(nextQty.toString(), emit);
  }

  void _onDecrementRequested(
    TradeDecrementRequested event,
    Emitter<TradeState> emit,
  ) {
    final current = int.tryParse(state.rawQty.trim());
    final nextQty = current == null || current <= 1
        ? 1
        : (current - 1).clamp(1, OrderExecutor.maxOrderQuantity);
    _emitUpdatedQty(nextQty.toString(), emit);
  }

  void _emitUpdatedQty(String rawQty, Emitter<TradeState> emit) {
    final ltp = _priceRepository.latest(state.symbol).ltp;
    final validation = TicketValidator.validate(
      rawQty: rawQty,
      side: state.side,
      symbol: state.symbol,
      ltp: ltp,
      portfolio: state.portfolio,
    );
    emit(
      state.copyWith(
        rawQty: rawQty,
        inlineError: validation.errorMessage,
        clearInlineError: validation.errorMessage == null,
        clearSubmissionError: true,
      ),
    );
  }

  void _onPortfolioUpdated(
    _TradePortfolioUpdated event,
    Emitter<TradeState> emit,
  ) {
    final ltp = _priceRepository.latest(state.symbol).ltp;
    final validation = TicketValidator.validate(
      rawQty: state.rawQty,
      side: state.side,
      symbol: state.symbol,
      ltp: ltp,
      portfolio: event.portfolio,
    );
    emit(
      state.copyWith(
        portfolio: event.portfolio,
        inlineError: validation.errorMessage,
        clearInlineError: validation.errorMessage == null,
      ),
    );
  }

  Future<void> _onSubmitted(
    TradeSubmitted event,
    Emitter<TradeState> emit,
  ) async {
    if (state.isSubmitting || state.executedOrder != null) {
      return;
    }

    emit(
      state.copyWith(
        isSubmitting: true,
        clearInlineError: true,
        clearSubmissionError: true,
      ),
    );

    final liveQuote = _priceRepository.latest(state.symbol);
    final currentPortfolio = _portfolioRepository.currentState;
    final validation = TicketValidator.validate(
      rawQty: state.rawQty,
      side: state.side,
      symbol: state.symbol,
      ltp: liveQuote.ltp,
      portfolio: currentPortfolio,
    );
    if (!validation.isValid) {
      emit(
        state.copyWith(
          isSubmitting: false,
          portfolio: currentPortfolio,
          inlineError: validation.errorMessage,
        ),
      );
      return;
    }

    final result = OrderExecutor.execute(
      currentPortfolio,
      OrderRequest(
        symbol: state.symbol,
        side: state.side,
        qty: validation.parsedQty!,
      ),
      liveQuote,
      _clock(),
    );

    switch (result) {
      case OrderFailure():
        emit(
          state.copyWith(
            isSubmitting: false,
            portfolio: currentPortfolio,
            inlineError: result.message,
          ),
        );
      case OrderSuccess():
        try {
          await _portfolioRepository.save(result.nextState);
          emit(
            state.copyWith(
              isSubmitting: false,
              portfolio: result.nextState,
              executedOrder: result.order,
              updatedBalance: result.nextState.wallet.balance,
            ),
          );
        } catch (_) {
          emit(
            state.copyWith(
              isSubmitting: false,
              portfolio: _portfolioRepository.currentState,
              submissionError: 'Unable to save order. Please try again.',
            ),
          );
        }
    }
  }

  @override
  Future<void> close() async {
    await _portfolioSub.cancel();
    return super.close();
  }
}
