import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:trading_app/core/money/money.dart';

import 'feed_config.dart';
import 'price_repository.dart';
import 'quote.dart';
import 'stock_catalog.dart';

/// Frame scheduling callback used to coalesce pending ticks onto the next frame.
typedef FrameScheduler = void Function(VoidCallback callback);

/// Single-timer mock market feed generating 5-paise random-walk ticks with frame conflation.
class MockFeed implements PriceRepository {
  /// Creates a [MockFeed] initialized at previous-close prices for [stocks].
  MockFeed({
    List<StockInfo>? stocks,
    Random? random,
    FeedConfig initialConfig = const FeedConfig(),
    FrameScheduler? scheduleFrame,
  })  : _stocks = List.unmodifiable(stocks ?? StockCatalog.stocks),
        _random = random ?? Random(),
        _configNotifier = ValueNotifier<FeedConfig>(initialConfig),
        _scheduleFrame = scheduleFrame ?? _defaultScheduleFrame {
    for (final stock in _stocks) {
      final initialQuote = Quote(
        symbol: stock.symbol,
        ltp: stock.prevClose,
        prevClose: stock.prevClose,
      );
      _notifiers[stock.symbol] = ValueNotifier<Quote>(initialQuote);
      _workingQuotes[stock.symbol] = initialQuote;
      _boundsBySymbol[stock.symbol] = priceBoundsPaise(stock.prevClose.paise);
    }
  }

  static const List<int> _stepMultipliers = [-3, -2, -1, 1, 2, 3];
  static const Duration _highRateTimerInterval = Duration(milliseconds: 16);

  final List<StockInfo> _stocks;
  final Random _random;
  final ValueNotifier<FeedConfig> _configNotifier;
  final FrameScheduler _scheduleFrame;

  final Map<String, ValueNotifier<Quote>> _notifiers = {};
  final Map<String, Quote> _workingQuotes = {};
  final Map<String, (int, int)> _boundsBySymbol = {};
  final Map<String, Quote> _pendingQuotes = {};

  final Stopwatch _stopwatch = Stopwatch();
  Timer? _timer;
  bool _running = false;
  bool _flushScheduled = false;
  bool _disposed = false;
  int _nextStockIndex = 0;
  int _emittedSinceReset = 0;

  static void _defaultScheduleFrame(VoidCallback callback) {
    SchedulerBinding.instance.scheduleFrameCallback((_) => callback());
  }

  /// Computes inclusive 5-paise-aligned `[min, max]` bounds within ±10% of [prevClosePaise].
  @visibleForTesting
  static (int, int) priceBoundsPaise(int prevClosePaise) {
    final maxDelta = (prevClosePaise * 10) ~/ 100;
    final rawMin = prevClosePaise - maxDelta;
    final rawMax = prevClosePaise + maxDelta;
    final minMod = rawMin % StockCatalog.tickSizePaise;
    final minAligned = minMod == 0
        ? rawMin
        : rawMin + (StockCatalog.tickSizePaise - minMod);
    final maxAligned = rawMax - (rawMax % StockCatalog.tickSizePaise);
    return (minAligned, maxAligned);
  }

  @override
  List<StockInfo> get stocks => _stocks;

  @override
  ValueListenable<FeedConfig> get config => _configNotifier;

  @override
  ValueListenable<Quote> quoteOf(String symbol) {
    final notifier = _notifiers[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }
    return notifier;
  }

  @override
  Quote latest(String symbol) => quoteOf(symbol).value;

  /// Starts generating ticks according to the current [config].
  void start() {
    if (_disposed || _running) {
      return;
    }
    _running = true;
    if (!_configNotifier.value.paused) {
      _startTimer();
    }
  }

  @override
  void setTicksPerSecondPerStock(int ticksPerSecondPerStock) {
    if (_disposed || ticksPerSecondPerStock <= 0) {
      return;
    }
    if (_configNotifier.value.ticksPerSecondPerStock == ticksPerSecondPerStock) {
      return;
    }
    _configNotifier.value = _configNotifier.value.copyWith(
      ticksPerSecondPerStock: ticksPerSecondPerStock,
    );
    if (_running && !_configNotifier.value.paused) {
      _restartTimer();
    }
  }

  @override
  void pause() {
    if (_disposed || _configNotifier.value.paused) {
      return;
    }
    _stopTimer();
    _pendingQuotes.clear();
    _flushScheduled = false;
    for (final entry in _notifiers.entries) {
      _workingQuotes[entry.key] = entry.value.value;
    }
    _configNotifier.value = _configNotifier.value.copyWith(paused: true);
  }

  @override
  void resume() {
    if (_disposed) {
      return;
    }
    _running = true;
    if (_configNotifier.value.paused) {
      _configNotifier.value = _configNotifier.value.copyWith(paused: false);
    }
    if (_timer == null) {
      _startTimer();
    }
  }

  /// Generates [count] ticks synchronously into the pending frame buffer (for tests).
  @visibleForTesting
  void generateTicks(int count) {
    if (_disposed || _stocks.isEmpty || count <= 0) {
      return;
    }
    for (var i = 0; i < count; i++) {
      final symbol = _stocks[_nextStockIndex].symbol;
      _nextStockIndex = (_nextStockIndex + 1) % _stocks.length;
      _produceTickFor(symbol);
    }
    _ensureFlushScheduled();
  }

  /// Flushes pending conflated quotes synchronously into symbol notifiers (for tests).
  @visibleForTesting
  void flushPendingForTesting() => _flushPending();

  void _startTimer() {
    if (_stocks.isEmpty || _timer != null) {
      return;
    }
    final totalRate =
        _configNotifier.value.ticksPerSecondPerStock * _stocks.length;
    _emittedSinceReset = 0;
    _stopwatch
      ..reset()
      ..start();

    final interval = totalRate <= 50
        ? Duration(milliseconds: 1000 ~/ totalRate)
        : _highRateTimerInterval;
    _timer = Timer.periodic(interval, (_) => _onTimerTick(totalRate));
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    _stopwatch.stop();
  }

  void _restartTimer() {
    _stopTimer();
    _startTimer();
  }

  void _onTimerTick(int totalRate) {
    if (_disposed || _configNotifier.value.paused || _stocks.isEmpty) {
      return;
    }
    final targetTotal = (_stopwatch.elapsedMicroseconds * totalRate) ~/ 1000000;
    var due = targetTotal - _emittedSinceReset;
    if (due <= 0) {
      due = 1;
    } else if (due > totalRate) {
      due = totalRate;
      _emittedSinceReset = targetTotal - due;
    }
    _emittedSinceReset += due;
    generateTicks(due);
  }

  void _produceTickFor(String symbol) {
    final current = _workingQuotes[symbol]!;
    final (minPaise, maxPaise) = _boundsBySymbol[symbol]!;
    final step =
        _stepMultipliers[_random.nextInt(_stepMultipliers.length)] *
            StockCatalog.tickSizePaise;
    final nextPaise = (current.ltp.paise + step).clamp(minPaise, maxPaise);
    final nextQuote = current.copyWith(ltp: Money(nextPaise));
    _workingQuotes[symbol] = nextQuote;
    _pendingQuotes[symbol] = nextQuote;
  }

  void _ensureFlushScheduled() {
    if (_flushScheduled || _pendingQuotes.isEmpty) {
      return;
    }
    _flushScheduled = true;
    _scheduleFrame(_flushPending);
  }

  void _flushPending() {
    _flushScheduled = false;
    if (_disposed || _pendingQuotes.isEmpty) {
      _pendingQuotes.clear();
      return;
    }
    final batch = List<Quote>.of(_pendingQuotes.values);
    _pendingQuotes.clear();
    for (final quote in batch) {
      _notifiers[quote.symbol]!.value = quote;
    }
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _running = false;
    _stopTimer();
    _pendingQuotes.clear();
    _configNotifier.dispose();
    for (final notifier in _notifiers.values) {
      notifier.dispose();
    }
  }
}
