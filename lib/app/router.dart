import 'package:go_router/go_router.dart';
import 'package:trading_app/app/shell/app_shell.dart';
import 'package:trading_app/features/holdings/presentation/holdings_screen.dart';
import 'package:trading_app/features/market/presentation/market_screen.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_screen.dart';

/// Named route paths for top-level navigation destinations.
abstract final class AppRoutes {
  static const String market = '/market';
  static const String watchlist = '/watchlist';
  static const String holdings = '/holdings';
}

/// Builds the application router with an indexed-stack bottom navigation shell.
GoRouter createAppRouter({String initialLocation = AppRoutes.market}) {
  return GoRouter(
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
                builder: (context, state) => const MarketScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.watchlist,
                builder: (context, state) => const WatchlistScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.holdings,
                builder: (context, state) => const HoldingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
