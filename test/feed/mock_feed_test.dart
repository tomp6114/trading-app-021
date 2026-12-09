import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/feed/feed_config.dart';
import 'package:trading_app/feed/mock_feed.dart';
import 'package:trading_app/feed/stock_catalog.dart';

void main() {
  group('MockFeed bounds and tick size', () {
    test('moves prices strictly in 5-paise steps clamped within +/-10% of prevClose', () {
      final scheduled = <VoidCallback>[];
      final feed = MockFeed(
        random: Random(42),
        scheduleFrame: scheduled.add,
      );
      addTearDown(feed.dispose);

      // Run 5,000 ticks across the 10 stocks (500 ticks per stock) and flush periodically.
      for (var batch = 0; batch < 100; batch++) {
        feed.generateTicks(50);
        while (scheduled.isNotEmpty) {
          scheduled.removeAt(0)();
        }
        for (final stock in StockCatalog.stocks) {
          final quote = feed.latest(stock.symbol);
          final prev = stock.prevClose.paise;
          final (minBound, maxBound) = MockFeed.priceBoundsPaise(prev);

          expect(quote.ltp.paise % StockCatalog.tickSizePaise, 0);
          expect(quote.ltp.paise, inInclusiveRange(minBound, maxBound));
          expect((quote.ltp.paise - prev).abs() * 100, lessThanOrEqualTo(prev * 10));
        }
      }
    });

    test('priceBoundsPaise aligns odd prices inward within +/-10%', () {
      final (minBound, maxBound) = MockFeed.priceBoundsPaise(1015);
      expect(minBound, 915);
      expect(maxBound, 1115);
      expect(minBound % 5, 0);
      expect(maxBound % 5, 0);
    });
  });

  group('MockFeed frame conflation and isolation', () {
    test('conflates multiple ticks in the same frame into one notification per symbol', () {
      final scheduled = <VoidCallback>[];
      final feed = MockFeed(
        random: Random(7),
        scheduleFrame: scheduled.add,
      );
      addTearDown(feed.dispose);

      var relianceNotifications = 0;
      var tcsNotifications = 0;
      feed.quoteOf('RELIANCE').addListener(() => relianceNotifications++);
      feed.quoteOf('TCS').addListener(() => tcsNotifications++);

      // 30 ticks = 3 ticks per stock before a single frame callback runs.
      feed.generateTicks(30);
      expect(scheduled.length, 1);
      expect(relianceNotifications, 0);
      expect(tcsNotifications, 0);

      // Flush the single scheduled frame.
      scheduled.removeAt(0)();
      expect(relianceNotifications, lessThanOrEqualTo(1));
      expect(tcsNotifications, lessThanOrEqualTo(1));
    });

    test('notifies only the listener of the updated symbol', () {
      final scheduled = <VoidCallback>[];
      final feed = MockFeed(
        stocks: const [
          StockInfo(
            symbol: 'RELIANCE',
            name: 'Reliance Industries',
            prevClose: Money.fromRupees(2950),
          ),
          StockInfo(
            symbol: 'TCS',
            name: 'Tata Consultancy Services',
            prevClose: Money.fromRupees(4100),
          ),
        ],
        random: Random(1),
        scheduleFrame: scheduled.add,
      );
      addTearDown(feed.dispose);

      var relianceCalls = 0;
      var tcsCalls = 0;
      feed.quoteOf('RELIANCE').addListener(() => relianceCalls++);
      feed.quoteOf('TCS').addListener(() => tcsCalls++);

      // Generate exactly 1 tick -> hits only index 0 (RELIANCE).
      feed.generateTicks(1);
      scheduled.removeAt(0)();

      expect(relianceCalls, 1);
      expect(tcsCalls, 0);
      expect(
        feed.latest('RELIANCE'),
        isNot(equals(feed.quoteOf('RELIANCE').value.copyWith(ltp: const Money.fromRupees(2950)))),
      );
    });
  });

  group('MockFeed config, pause, and resume', () {
    test('updates tick rate and preserves last price across pause and resume', () {
      final scheduled = <VoidCallback>[];
      final feed = MockFeed(
        random: Random(11),
        scheduleFrame: scheduled.add,
      );
      addTearDown(feed.dispose);

      expect(feed.config.value, const FeedConfig(ticksPerSecondPerStock: 2, paused: false));

      feed.setTicksPerSecondPerStock(50);
      expect(feed.config.value.ticksPerSecondPerStock, 50);

      feed.generateTicks(10);
      scheduled.removeAt(0)();
      final pausedPrice = feed.latest('INFY');

      feed.pause();
      expect(feed.config.value.paused, isTrue);
      expect(feed.latest('INFY'), pausedPrice);

      feed.resume();
      expect(feed.config.value.paused, isFalse);
      expect(feed.latest('INFY'), pausedPrice);
    });

    testWidgets('single timer and SchedulerBinding flush ticks under default scheduler', (
      tester,
    ) async {
      final feed = MockFeed(
        random: Random(99),
        initialConfig: const FeedConfig(ticksPerSecondPerStock: 5),
      );

      var relianceUpdates = 0;
      feed.quoteOf('RELIANCE').addListener(() => relianceUpdates++);

      feed.start();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      expect(relianceUpdates, greaterThanOrEqualTo(1));
      expect(feed.latest('RELIANCE').ltp.paise % StockCatalog.tickSizePaise, 0);
      feed.dispose();
    });
  });
}
