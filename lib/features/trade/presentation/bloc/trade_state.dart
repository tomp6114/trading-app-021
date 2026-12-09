part of 'trade_bloc.dart';

/// Immutable UI state for the Buy/Sell order ticket.
class TradeState extends Equatable {
  const TradeState({
    required this.symbol,
    required this.side,
    required this.rawQty,
    required this.portfolio,
    this.isSubmitting = false,
    this.inlineError,
    this.submissionError,
    this.executedOrder,
    this.updatedBalance,
  });

  final String symbol;
  final OrderSide side;
  final String rawQty;
  final PortfolioState portfolio;
  final bool isSubmitting;
  final String? inlineError;
  final String? submissionError;
  final Order? executedOrder;
  final Money? updatedBalance;

  /// Validates the current quantity input against [ltp] and current [portfolio].
  TicketValidationResult validateAt(Money ltp) {
    return TicketValidator.validate(
      rawQty: rawQty,
      side: side,
      symbol: symbol,
      ltp: ltp,
      portfolio: portfolio,
    );
  }

  TradeState copyWith({
    OrderSide? side,
    String? rawQty,
    PortfolioState? portfolio,
    bool? isSubmitting,
    String? inlineError,
    bool clearInlineError = false,
    String? submissionError,
    bool clearSubmissionError = false,
    Order? executedOrder,
    Money? updatedBalance,
  }) {
    return TradeState(
      symbol: symbol,
      side: side ?? this.side,
      rawQty: rawQty ?? this.rawQty,
      portfolio: portfolio ?? this.portfolio,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      inlineError: clearInlineError ? null : (inlineError ?? this.inlineError),
      submissionError: clearSubmissionError
          ? null
          : (submissionError ?? this.submissionError),
      executedOrder: executedOrder ?? this.executedOrder,
      updatedBalance: updatedBalance ?? this.updatedBalance,
    );
  }

  @override
  List<Object?> get props => [
        symbol,
        side,
        rawQty,
        portfolio,
        isSubmitting,
        inlineError,
        submissionError,
        executedOrder,
        updatedBalance,
      ];
}
