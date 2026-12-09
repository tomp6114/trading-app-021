import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/format/inr_formatter.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/percent.dart';
import 'package:trading_app/core/storage/versioned_json_storage.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_bloc.dart';
import 'package:trading_app/features/holdings/presentation/holdings_screen.dart';
import 'package:trading_app/features/holdings/presentation/holdings_sort.dart';
import 'package:trading_app/features/market/presentation/market_screen.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_state.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';
import 'package:trading_app/feed/feed_config.dart';
import 'package:trading_app/feed/mock_feed.dart';
import 'package:trading_app/feed/price_repository.dart';
import 'package:trading_app/feed/stock_catalog.dart';

void main() {
  testWidgets('MarketScreen and HoldingsScreen stay consistent under 50 ticks/sec per stock', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final portfolioRepo = PortfolioRepository(SharedPreferencesJsonStorage(prefs));
    await portfolioRepo.save(
      PortfolioState(
        wallet: const Wallet(balance: Money.fromRupees(500000)),
        holdings: {
          'RELIANCE': const Holding(
            symbol: 'RELIANCE',
            qty: 20,
            invested: Money.fromRupees(59000),
          ),
          'TCS': const Holding(
            symbol: 'TCS',
            qty: 10,
            invested: Money.fromRupees(41000),
          ),
          'INFY': const Holding(
            symbol: 'INFY',
            qty: 30,
            invested: Money.fromRupees(55500),
          ),
          'HDFCBANK': const Holding(
            symbol: 'HDFCBANK',
            qty: 25,
            invested: Money.fromRupees(43000),
          ),
          'ICICIBANK': const Holding(
            symbol: 'ICICIBANK',
            qty: 40,
            invested: Money.fromRupees(51200),
          ),
        },
      ),
    );

    final feed = MockFeed(
      random: Random(123),
      initialConfig: const FeedConfig(ticksPerSecondPerStock: 50),
    )..start();

    var sortNotifications = 0;
    final sortController = ThrottledHoldingsOrderController(
      priceRepository: feed,
    )..addListener(() => sortNotifications++);
    sortController.configure(
      holdings: portfolioRepo.currentState.holdings.values.toList(),
      sortBy: HoldingsSortBy.pnlDesc,
    );

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<PriceRepository>.value(value: feed),
          RepositoryProvider<PortfolioRepository>.value(value: portfolioRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const DefaultTabController(
            length: 2,
            child: Scaffold(
              body: TabBarView(
                children: [
                  MarketScreen(),
                  HoldingsScreen(),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // Pump 60 frames (~1 second at ~16ms/frame) under 500 ticks/sec load.
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(tester.takeException(), isNull);
    expect(sortNotifications, lessThanOrEqualTo(3));

    // Verify all 10 stock quotes remain on 5-paise steps within +/-10%.
    for (final stock in StockCatalog.stocks) {
      final quote = feed.latest(stock.symbol);
      final (minBound, maxBound) = MockFeed.priceBoundsPaise(stock.prevClose.paise);
      expect(quote.ltp.paise % StockCatalog.tickSizePaise, 0);
      expect(quote.ltp.paise, inInclusiveRange(minBound, maxBound));
    }

    // Switch to Holdings tab and verify summary equals exact sum of rows.
    final tabController = DefaultTabController.of(
      tester.element(find.byType(TabBarView)),
    );
    tabController.animateTo(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    var investedPaise = 0;
    var currentPaise = 0;
    for (final holding in portfolioRepo.currentState.holdings.values) {
      final ltp = feed.latest(holding.symbol).ltp;
      investedPaise += holding.invested.paise;
      currentPaise += holding.currentValue(ltp).paise;
    }
    final totalPnl = Money(currentPaise - investedPaise);
    final totalBps = pnlPercentBps(totalPnl, Money(investedPaise));

    expect(find.text(InrFormatter.format(Money(currentPaise))), findsOneWidget);
    expect(
      find.text(InrFormatter.formatPnlWithBps(totalPnl, totalBps)),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    sortController.dispose();
    feed.dispose();
    portfolioRepo.dispose();
  });
}
