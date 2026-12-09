import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app/app/shell/app_shell.dart';
import 'package:trading_app/features/holdings/presentation/holdings_screen.dart';
import 'package:trading_app/features/market/presentation/market_screen.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/trade/presentation/order_confirmation_screen.dart';
import 'package:trading_app/features/trade/presentation/trade_ticket_screen.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_screen.dart';

/// Named route paths for top-level tabs and pushed trade screens.
abstract final class AppRoutes {
  static const String market = '/market';
  static const String watchlist = '/watchlist';
  static const String holdings = '/holdings';
  static const String tradePattern = '/trade/:symbol';
  static const String tradeConfirmation = '/trade-confirmation';

  static String trade(String symbol) => '/trade/$symbol';
}

/// Builds the application router with a bottom-nav shell and full-screen trade routes.
GoRouter createAppRouter({String initialLocation = AppRoutes.market}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.market,
                builder: (context, state) => MarketScreen(
                  onSelectStock: (symbol) =>
                      context.push(AppRoutes.trade(symbol)),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.watchlist,
                builder: (context, state) => WatchlistScreen(
                  onSelectStock: (symbol) =>
                      context.push(AppRoutes.trade(symbol)),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.holdings,
                builder: (context, state) => HoldingsScreen(
                  onSelectStock: (symbol) =>
                      context.push(AppRoutes.trade(symbol)),
                  onExploreMarket: () => context.go(AppRoutes.market),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.tradePattern,
        builder: (context, state) {
          final symbol = state.pathParameters['symbol'] ?? '';
          final initialSide = state.extra is OrderSide
              ? state.extra as OrderSide
              : OrderSide.buy;
          return TradeTicketScreen(
            symbol: symbol,
            initialSide: initialSide,
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.tradeConfirmation,
        builder: (context, state) {
          final args = state.extra as OrderConfirmationArgs;
          return OrderConfirmationScreen(args: args);
        },
      ),
    ],
  );
}
