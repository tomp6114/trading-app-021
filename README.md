# 021 Trade — Simulated NSE Equities Trading App

A simulated NSE equities trading app built in Flutter for the 021 Trade assignment. It provides four core workflows—**Market (live prices)**, **Watchlists**, **Buy/Sell Ticket**, and **Holdings**—driven by an app-scoped mock market-data feed with local persistence. There is no real backend or brokerage connectivity.

## Run

Requirements: Flutter SDK on the **stable** channel (Dart SDK `^3.11.4`). No API keys, code generation, or external services are required.

```bash
flutter pub get
flutter run
```

To verify 50 ticks/sec/stock rendering performance on a physical device or emulator:

```bash
flutter run --profile
```

## Features

- **Market (Live prices):** Streams the 10 supported NSE equities (`RELIANCE`, `TCS`, `INFY`, `HDFCBANK`, `ICICIBANK`, `SBIN`, `ITC`, `LT`, `BHARTIARTL`, `AXISBANK`) with LTP, signed day change, percentage change, and a 180 ms green/red flash on price updates. Includes a `Feed tick rate` sheet supporting `1/s`, `2/s` (default), `5/s`, `10/s`, and `50/s` per stock plus manual Pause/Resume.
- **Watchlist:** Multiple named watchlists (create, rename, delete with confirmation, trimmed 1–24 char names unique case-insensitively), live-updating 10-stock search/picker sheet, `ReorderableListView` drag handles, swipe/button removal, empty state, and local persistence (`watchlists_v1`).
- **Buy/Sell ticket:** Market orders executed against the latest live quote at submit time, side toggle (Buy/Sell), integer quantity stepper/input, live order value and available balance / held shares preview, inline validation, double-submit guard, and an `Order executed` confirmation screen.
- **Holdings:** Live portfolio summary card (`Invested`, `Current value`, `Total P&L`), per-holding live value/P&L rows, sort modes (`P&L` desc default, `Symbol` A–Z, `Value` desc) with 1-second throttled re-sorting, empty state with `Explore market` action, and a `Recent orders` bottom sheet. Persisted atomically under `portfolio_v1` with a ₹10,00,000.00 starting wallet.

## Design decisions

### Architecture
Feature-first layout with strict downward dependencies (`presentation -> domain <- data`, and `core/` / `feed/` never import from `features/`):

- **`flutter_bloc` + `equatable`** manage user actions and persisted feature state (`WatchlistBloc`, `TradeBloc`, `HoldingsBloc`) via pure domain logic (`OrderExecutor`, `WatchlistNameValidator`) and versioned local storage (`PortfolioRepository`, `WatchlistRepository`).
- **`ValueListenable` per symbol** isolates live price updates from feature BLoCs. `PriceRepository.quoteOf(symbol)` exposes one `ValueNotifier<Quote>` per stock so each row listens only to its own symbol via `ValueListenableBuilder` wrapped in `RepaintBoundary` and keyed by `ValueKey(symbol)`.
- **`go_router`** provides a 3-tab bottom-navigation shell (`StatefulShellRoute.indexedStack` for `/market`, `/watchlist`, `/holdings`) plus root-navigator pushed trade routes (`/trade/:symbol` and `/trade-confirmation`).

### Realtime behaviour
- A single `MockFeed` instance is created in `main.dart` and scoped at the app root so prices remain current across tabs and navigation.
- A single timer generates random-walk moves in integer 5-paise steps (NSE tick size ₹0.05) clamped to ±10% of each stock's previous close.
- Updates are coalesced in memory (`_pendingQuotes`) and flushed in one synchronous frame callback batch (`SchedulerBinding.scheduleFrameCallback`). At 50 ticks/sec/stock (500 ticks/sec total), each row still rebuilds at most once per frame, and all summary totals remain consistent with individual rows.
- `HoldingsScreen` updates per-row P&L and summary totals on every frame batch while `ThrottledHoldingsOrderController` throttles tick-triggered list re-sorting to at most once per second.
- `TradingApp` pauses the feed automatically when backgrounded via `AppLifecycleListener` and resumes only if the feed was not manually paused by the user.

### Money handling
- **Zero `double` in domain, storage, or arithmetic.** All monetary amounts are stored as integer paise (`Money`), quantities as `int`, and percentages as integer basis points (`percent.dart` using `divideHalfAwayFromZero`).
- Average cost (`invested / qty`, half-up to paise) is derived on read rather than stored. Partial sells reduce `invested` proportionally via integer half-up division; full sells remove the holding and reset invested capital to zero.
- Order quantities are bounded to `1..10,000`.
- `intl` is confined strictly to `InrFormatter` at the UI edge to render Indian grouping (`₹1,23,456.78`), 2 decimal places, and explicit `+`/`-` signs.

### Errors and edge cases
- **Inline ticket validation (`TicketValidator`):** Enforces whole numbers (`Enter a whole number`), positive minimum (`Quantity must be at least 1`), upper cap (`Maximum quantity is 10,000`), live balance check (`Insufficient balance`), and held share check (`You hold only N shares`), keeping submit disabled while invalid.
- **Submit-time re-check & double-tap guard:** `TradeBloc` re-reads `PriceRepository.latest(symbol)` on submit, runs `OrderExecutor.execute` as a pure function, awaits atomic persistence (`portfolio_v1`), and rolls back on `StorageWriteException`.
- **Corrupt / missing storage recovery:** `SharedPreferencesJsonStorage` tags payloads with a schema version and validates all field types/bounds (`Money`, non-negative balances, positive holding quantities, valid order sides, catalog symbols); corrupt or mismatched payloads fall back cleanly to the default wallet (`₹10,00,000.00`) and one empty watchlist (`Watchlist 1`).

### Dense data UI
- Dark-only terminal theme defined exclusively via tokens in `lib/app/theme/` (`AppColors`, `AppSpacing`, `AppRadius`, `AppTypography`), bundled with the **Inter** font family (`assets/fonts/`).
- `FontFeature.tabularFigures()` on every price, quantity, percentage, and P&L label keeps rapidly ticking columns aligned without horizontal jitter.
- Color is never the sole indicator: every change and P&L value includes an explicit `+`/`-` sign and directional triangle (`▲` / `▼`).
- 48 px minimum tap targets, 16 px horizontal gutters, and 1 px dividers across rows.

## Project structure

```text
lib/
  main.dart                     App bootstrap, storage load, MockFeed init
  app/
    app.dart                    TradingApp root, lifecycle pause/resume, theme
    router.dart                 go_router shell + full-screen trade routes
    shell/app_shell.dart        Bottom navigation bar (Market, Watchlist, Holdings)
    theme/                      Design tokens, typography (tabular figures), dark ThemeData
  core/
    format/inr_formatter.dart   Indian grouping currency & signed/bps formatters
    money/                      Money value type (int paise) & basis-point helpers
    storage/                    VersionedJsonStorage + SharedPreferences implementation
    widgets/                    PriceText, ChangeText, StockQuoteRow (180 ms flash)
  feed/                         StockCatalog (10 NSE stocks), Quote, FeedConfig, MockFeed
  features/
    market/                     MarketScreen + FeedDebugSheet (1/2/5/10/50 per sec)
    portfolio/
      domain/                   Wallet, Holding, Order, PortfolioState, OrderExecutor
      data/                     PortfolioRepository (portfolio_v1)
    trade/
      validation/               TicketValidator (inline validation rules)
      presentation/             TradeBloc, TradeTicketScreen, OrderConfirmationScreen
    watchlist/
      domain/                   Watchlist, WatchlistsState, WatchlistNameValidator
      data/                     WatchlistRepository (watchlists_v1)
      presentation/             WatchlistBloc, WatchlistScreen, AddStocksSheet, dialogs
    holdings/                   HoldingsBloc, HoldingsSummaryCard, HoldingRow, OrdersSheet, throttled sort
test/                           Unit and widget tests mirroring lib/
```

## Tests

```bash
flutter analyze
flutter test
```

The test suite (`test/`) covers:
- Integer `Money` arithmetic and half-away-from-zero basis-point helpers (`money_test.dart`, `inr_formatter_test.dart`)
- `OrderExecutor` rules—buy, weighted average buy, partial sell, sell-to-zero, insufficient balance, oversell (`order_executor_test.dart`)
- Inline ticket validation and `TradeBloc` submit/persistence/error flows (`ticket_validator_test.dart`, `trade_bloc_test.dart`, `trade_screens_test.dart`)
- `MockFeed` bounds (±10%), 5-paise tick alignment, frame conflation, and 50 ticks/sec/stock load (`mock_feed_test.dart`, `high_load_feed_test.dart`)
- Watchlist CRUD, reorder price-identity preservation, Holdings throttled sorting, end-to-end navigation flows, and corrupt storage recovery (`watchlist_*_test.dart`, `holdings_*_test.dart`, `app_shell_test.dart`, `corrupt_storage_recovery_test.dart`)


## Walkthrough video

Recorded on a Xiaomi 14 Civi running a release APK (flutter build apk --release), demonstrating Market (tick-rate switching & live flashes), 
Watchlist (CRUD, drag-reorder, removal, multi-list), Buy/Sell ticket (validation, insufficient balance, 
oversell), Holdings (live P&L, sorting, recent orders), and persistence across an app restart:

[Watch walkthrough video](https://drive.google.com/file/d/1xCmk2UbI0BgKXlnTZzdENA6isEdP6gvt/view?usp=drivesdk)

## Known limitations

- **Simulated data only:** Quotes are generated locally by `MockFeed` using a bounded random walk anchored at static previous-close values; there is no historical chart, intraday OHLC data, or brokerage API integration.
- **Market orders only:** The trade ticket executes immediate simulated market orders at `PriceRepository.latest(symbol)` without limit/stop-loss order types, brokerage fees, or tax calculation.
- **No multi-device sync:** Portfolio and watchlist states persist locally via `SharedPreferences`. Clearing app data resets to the default ₹10,00,000.00 wallet and empty `Watchlist 1`.
