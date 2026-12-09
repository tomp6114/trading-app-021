import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/features/holdings/presentation/holdings_screen.dart';
import 'package:trading_app/features/market/presentation/market_screen.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_screen.dart';
import 'package:trading_app/feed/mock_feed.dart';
import 'package:trading_app/feed/price_repository.dart';

void main() {
  testWidgets('TradingApp starts on Market and switches bottom nav tabs', (
    tester,
  ) async {
    await tester.pumpWidget(const TradingApp());
    await tester.pumpAndSettle();

    expect(find.byType(MarketScreen), findsOneWidget);
    expect(find.text('NSE · LIVE'), findsOneWidget);

    final theme = Theme.of(tester.element(find.byType(MarketScreen)));
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(theme.brightness, Brightness.dark);

    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();
    expect(find.byType(WatchlistScreen), findsOneWidget);

    await tester.tap(find.text('Holdings'));
    await tester.pumpAndSettle();
    expect(find.byType(HoldingsScreen), findsOneWidget);

    await tester.tap(find.text('Market'));
    await tester.pumpAndSettle();
    expect(find.byType(MarketScreen), findsOneWidget);
  });

  testWidgets('bottom navigation respects 48px tap targets and large text scale', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(
          size: Size(360, 640),
          textScaler: TextScaler.linear(2.0),
        ),
        child: TradingApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    for (final label in ['Market', 'Watchlist', 'Holdings']) {
      final size = tester.getSize(find.ancestor(
        of: find.text(label),
        matching: find.byType(InkWell),
      ));
      expect(size.height, greaterThanOrEqualTo(AppSpacing.tapTarget));
    }
  });

  testWidgets('pauses MockFeed when app is backgrounded and resumes from last price', (
    tester,
  ) async {
    final feed = MockFeed(random: Random(5))..start();

    await tester.pumpWidget(TradingApp(priceRepository: feed));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();

    final repo = RepositoryProvider.of<PriceRepository>(
      tester.element(find.byType(MarketScreen)),
    );
    expect(repo, same(feed));
    expect(feed.config.value.paused, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(feed.config.value.paused, isTrue);

    final pausedPrice = feed.latest('RELIANCE');
    await tester.pump(const Duration(milliseconds: 250));
    expect(feed.latest('RELIANCE'), pausedPrice);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(feed.config.value.paused, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    feed.dispose();
  });

  testWidgets('navigates Market -> TradeTicket -> OrderConfirmation -> Holdings', (
    tester,
  ) async {
    await tester.pumpWidget(const TradingApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('RELIANCE'));
    await tester.pumpAndSettle();

    expect(find.text('Buy RELIANCE'), findsOneWidget);
    await tester.tap(find.text('Buy RELIANCE'));
    await tester.pumpAndSettle();

    expect(find.text('Order executed'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.byType(HoldingsScreen), findsOneWidget);
    expect(find.text('1 stock'), findsOneWidget);

    // Sell all held RELIANCE shares back to zero -> returns to empty Holdings.
    await tester.tap(find.byKey(const ValueKey('RELIANCE')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sell'));
    await tester.pump();
    await tester.tap(find.text('Sell RELIANCE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.byType(HoldingsScreen), findsOneWidget);
    expect(find.text('0 stocks'), findsOneWidget);
    expect(find.text('No holdings yet'), findsOneWidget);
  });

  testWidgets('manual feed pause is preserved across background and resume', (
    tester,
  ) async {
    final feed = MockFeed(random: Random(8))..start();

    await tester.pumpWidget(TradingApp(priceRepository: feed));
    await tester.pump();

    feed.pause();
    expect(feed.config.value.paused, isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(feed.config.value.paused, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    feed.dispose();
  });
}
