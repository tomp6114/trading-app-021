import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_bloc.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/feed/price_repository.dart';
import 'package:trading_app/feed/quote.dart';

/// Purely sorts [holdings] according to [sortBy] using [latestQuote] snapshot.
List<Holding> sortHoldings(
  List<Holding> holdings,
  HoldingsSortBy sortBy,
  Quote Function(String symbol) latestQuote,
) {
  final sorted = List<Holding>.of(holdings);
  sorted.sort((a, b) {
    final cmp = switch (sortBy) {
      HoldingsSortBy.pnlDesc => b
          .pnl(latestQuote(b.symbol).ltp)
          .paise
          .compareTo(a.pnl(latestQuote(a.symbol).ltp).paise),
      HoldingsSortBy.symbolAsc => a.symbol.compareTo(b.symbol),
      HoldingsSortBy.valueDesc => b
          .currentValue(latestQuote(b.symbol).ltp)
          .paise
          .compareTo(a.currentValue(latestQuote(a.symbol).ltp).paise),
    };
    return cmp != 0 ? cmp : a.symbol.compareTo(b.symbol);
  });
  return sorted;
}

/// Maintains sorted holding symbols while throttling tick-driven re-sorts to at most once per second.
class ThrottledHoldingsOrderController extends ChangeNotifier {
  ThrottledHoldingsOrderController({
    required PriceRepository priceRepository,
    Duration throttleInterval = const Duration(seconds: 1),
    DateTime Function()? clock,
  })  : _priceRepository = priceRepository,
        _throttleInterval = throttleInterval,
        _clock = clock ?? DateTime.now;

  final PriceRepository _priceRepository;
  final Duration _throttleInterval;
  final DateTime Function() _clock;

  List<Holding> _holdings = const [];
  HoldingsSortBy _sortBy = HoldingsSortBy.pnlDesc;
  List<String> _orderedSymbols = const [];

  Listenable? _mergedQuotes;
  Timer? _trailingTimer;
  DateTime? _lastSortAt;
  bool _disposed = false;

  /// Current ordered list of held symbols.
  List<String> get orderedSymbols => _orderedSymbols;

  /// Updates holdings or sort mode, re-sorting immediately without throttle delay.
  void configure({
    required List<Holding> holdings,
    required HoldingsSortBy sortBy,
  }) {
    final holdingsChanged = !_sameHoldings(_holdings, holdings);
    final sortChanged = _sortBy != sortBy;
    if (!holdingsChanged && !sortChanged && _orderedSymbols.length == holdings.length) {
      return;
    }

    _holdings = List<Holding>.unmodifiable(holdings);
    _sortBy = sortBy;

    if (holdingsChanged) {
      _rebindQuoteListeners();
    }
    _applySortNow();
  }

  void _rebindQuoteListeners() {
    _mergedQuotes?.removeListener(_onHeldQuoteTick);
    if (_holdings.isEmpty) {
      _mergedQuotes = null;
      return;
    }
    _mergedQuotes = Listenable.merge([
      for (final holding in _holdings) _priceRepository.quoteOf(holding.symbol),
    ]);
    _mergedQuotes!.addListener(_onHeldQuoteTick);
  }

  void _onHeldQuoteTick() {
    if (_disposed || _holdings.length < 2 || _sortBy == HoldingsSortBy.symbolAsc) {
      return;
    }

    final now = _clock();
    final last = _lastSortAt;
    if (last == null || now.difference(last) >= _throttleInterval) {
      _trailingTimer?.cancel();
      _trailingTimer = null;
      _applySortNow();
      return;
    }

    if (_trailingTimer == null) {
      final remaining = _throttleInterval - now.difference(last);
      _trailingTimer = Timer(remaining, () {
        _trailingTimer = null;
        if (!_disposed) {
          _applySortNow();
        }
      });
    }
  }

  void _applySortNow() {
    _lastSortAt = _clock();
    final sorted = sortHoldings(
      _holdings,
      _sortBy,
      _priceRepository.latest,
    );
    final nextSymbols = List<String>.unmodifiable([
      for (final h in sorted) h.symbol,
    ]);
    if (!_sameStringList(_orderedSymbols, nextSymbols)) {
      _orderedSymbols = nextSymbols;
      notifyListeners();
    } else if (_orderedSymbols.isEmpty && nextSymbols.isEmpty) {
      _orderedSymbols = const [];
    }
  }

  static bool _sameHoldings(List<Holding> a, List<Holding> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _sameStringList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _trailingTimer?.cancel();
    _trailingTimer = null;
    _mergedQuotes?.removeListener(_onHeldQuoteTick);
    _mergedQuotes = null;
    super.dispose();
  }
}
