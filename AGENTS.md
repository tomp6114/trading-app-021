# AGENTS.md

Read this file fully before doing anything. It is the single source of rules and progress for this project, whichever AI tool is working (Antigravity, Claude, or others).

## 1. Project

Flutter trading app for a take-home assignment (021 Trade). Four features: **Watchlist, Live Prices, Buy/Sell Ticket, Holdings**. Simulated only: no real backend, mock market-data feed.

Hard constraints:
- Flutter **stable** channel. `flutter pub get && flutter run` must work with no extra setup.
- The 10 stocks only: RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK.
- The mock feed is the **single source of price data** for the whole app.
- Graders look at: clean code, architecture, realtime behaviour under load, money handling, edge cases, dense-data UI, commit history.

Design source of truth: `docs/design/DESIGN.md` (tokens, typography, voice) plus the Stitch project `393882797979141842` (read the screens through MCP before building each UI phase; if MCP is unavailable, use screenshots in `docs/design/screens/`). Stitch output is HTML. Rebuild everything natively in Flutter, never embed web views.

## 2. Packages (do not add others without asking the user)

`flutter_bloc`, `equatable`, `go_router`, `shared_preferences`, `intl`. Dev: `flutter_test`, `bloc_test` (optional), `flutter_lints`.
Font: bundle Inter in `assets/fonts/` (do not use `google_fonts`, it needs network). Fall back to the system font if the file is missing.

## 3. Architecture

Feature-first, light layering. Dependencies point downward only: `presentation -> domain <- data`. `core/` and `feed/` never import from `features/`.

```
lib/
  main.dart
  app/            app.dart, router.dart, theme/ (tokens from DESIGN.md), shell (bottom nav)
  core/
    money/        money.dart (int paise), basis-point percent helpers
    format/       INR + signed + percent formatters
    storage/      thin wrapper over shared_preferences (versioned JSON, safe load)
    widgets/      small shared widgets (e.g. PriceText, ChangeText)
  feed/           stock_catalog.dart, quote.dart, mock_feed.dart, price_repository.dart
  features/
    market/       presentation
    watchlist/    domain, data, presentation (WatchlistBloc)
    portfolio/    domain (wallet, holding, order, order_executor), data (repository) -- no UI
    trade/        presentation (TradeBloc, ticket, confirmation), validation
    holdings/     presentation (HoldingsBloc, sort, summary), small orders list
test/             mirrors lib/
```

### State management: BLoC for user actions, ValueListenable for prices
- One Bloc/Cubit per feature for **user actions and persisted state**: `WatchlistBloc`, `TradeBloc`, `HoldingsBloc`. Keep events/states small, `Equatable`, immutable.
- Prices do **not** go through blocs. `PriceRepository` exposes:
  - `ValueListenable<Quote> quoteOf(String symbol)`: one `ValueNotifier<Quote>` per symbol.
  - `Quote latest(String symbol)`: synchronous read.
  - `FeedConfig` (ticks/sec per stock), pausable.
- Price rows use `ValueListenableBuilder` on their own symbol only. A tick for TCS must rebuild only TCS widgets.
- Never `watch`/listen to "all quotes" in a list-level widget.
- Blocs and the order executor read prices with `latest(symbol)` at the moment they need them (never from a captured widget value).

## 4. Realtime rules (graded)

- One `MockFeed`, app-scoped (created in `main`, not per screen) so prices are current when returning to any screen.
- Generate ticks on a single timer. Prices move in integer **5-paise steps** (NSE tick = ₹0.05) as a bounded random walk, clamped to +/-10% of previous close.
- **Frame conflation:** apply updates in one batch per frame (latest value per symbol). At 50+ ticks/sec overall there must not be 50+ rebuilds/sec per row. All symbols in a batch are committed in the same synchronous pass so aggregates stay consistent.
- Tick rate is configurable: `FeedConfig.ticksPerSecondPerStock` (default 2). A small debug sheet on the Market screen offers presets 1 / 2 / 5 / 10 / 50.
- Pause the feed when the app is backgrounded (`AppLifecycleListener`), resume from the last price.
- Rows: `ValueKey(symbol)`, `RepaintBoundary` per row, flash = local animation (gain-container / loss-container, 180ms ease-out) inside the row, no layout animation.
- Reordering a list must never mix up prices: row identity is the symbol.
- Holdings: per-row P&L updates every tick. **Re-sorting is throttled to at most once per second**. The summary (invested, current value, P&L) is computed from the same quote snapshot as the rows, so it always equals the sum of rows.
- Verify at 50 ticks/sec in `flutter run --profile` on a real device or emulator before calling the phase done.

## 5. Money rules (graded)

- **No `double` in domain, storage or arithmetic.** Money is `int` paise. `Money` is an immutable value type (`==`, `+`, `-`, `* int`, comparison).
- Quantities are `int`. Parse user input with `int.tryParse` on the trimmed text, never `double.parse`.
- Change = `ltp - prevClose`. Percent is stored/computed as **basis points** using integer division with half-away-from-zero rounding (one shared helper, tested). Display bps as `x.xx%`.
- Holding stores `qty` and `investedPaise`. **Average cost is derived** (`invested / qty`, half-up to paise). Do not store average.
- Buy: `invested += qty * ltp`, `wallet -= qty * ltp`. Sell: `wallet += qty * ltp`, `invested -= round(invested * sellQty / qty)` using integer half-up division; if `sellQty == qty`, remove the holding and set invested to 0.
- P&L = `qty * ltp - invested`. P&L% = bps of invested. Guard division by zero.
- Max order quantity 10,000 (avoids integer overflow and silly input).
- `intl` is used **only** at the display edge. Format: `₹` prefix, Indian grouping (`₹1,23,456.78`), always 2 decimals, always `+`/`-` sign and arrow (`▲`/`▼`) on changes and P&L.
- Starting wallet: ₹10,00,000.00.
- Starting prices (also previous close): RELIANCE 2950.00, TCS 4100.00, INFY 1850.00, HDFCBANK 1720.00, ICICIBANK 1280.00, SBIN 820.00, ITC 465.00, LT 3650.00, BHARTIARTL 1650.00, AXISBANK 1180.00.

## 6. Order execution and persistence

- `OrderExecutor.execute(state, request, quote, now)` is a **pure function** returning either the new `PortfolioState` (wallet, holdings, appended order) or a typed failure. No I/O inside.
- `TradeBloc` flow: re-read `latest(symbol)` at submit -> re-validate against that price (balance / held qty, even if the screen showed OK a moment ago) -> execute -> persist -> only then emit success and navigate to confirmation. If persist fails, state does not change and an error is shown.
- Ignore submit while a previous submit is in flight (double-tap guard).
- Persist wallet + holdings + orders as **one** versioned JSON value (`portfolio_v1`) in a single write. Watchlists are `watchlists_v1`.
- Loading: if data is missing or corrupt, fall back to defaults (fresh wallet, one empty watchlist) and never crash.

Ticket validation messages (shown inline under the field):
- empty/non-numeric/fractional: `Enter a whole number`
- zero or negative: `Quantity must be at least 1`
- over max: `Maximum quantity is 10,000`
- Buy over balance: `Insufficient balance`
- Sell over held: `You hold only N shares`
Submit is disabled while invalid.

## 7. Watchlist rules

- Multiple lists: create, rename, delete (confirm before delete). Names trimmed, 1-24 chars, unique case-insensitively.
- Picker shows all 10 stocks with live price; already-added stocks are marked, no duplicates inside one list. The same stock may be in several lists and shows identical prices.
- Reorder with `ReorderableListView` (drag handle), keys = `ValueKey(symbol)`. If `onReorder` is flagged deprecated by the analyzer, use the replacement callback.
- Remove by swipe or button. Empty list shows: `No stocks in this watchlist` + `Add stocks`.
- Tapping a row opens the ticket pre-filled with that symbol (same for Holdings rows).

## 8. UI rules (from docs/design/DESIGN.md)

- Dark only. Tokens in `app/theme/`: no hard-coded colours or text styles inside widgets.
- Inter, with **tabular figures** (`FontFeature.tabularFigures()`) on every price, quantity, percent, P&L.
- Colour is never the only signal: sign + arrow always.
- 48px minimum tap targets, 16px gutters, 1px dividers, no shadows, no blur.
- Voice: factual, no exclamation marks, no emojis.
- Handle: empty states, large text scale (no overflow), small screens.

## 9. Code quality

- `flutter analyze` clean (zero issues) and `flutter test` green before every phase push.
- Unit tests required for: `Money` and percent helpers, `OrderExecutor` (buy, buy-average, partial sell, sell-to-zero, insufficient balance, oversell), ticket validation, feed bounds/tick-size. Keep tests focused, not exhaustive.
- Small files, no god widgets, no `print`, no commented-out code, no TODOs left at the end.
- Public classes in domain/feed get a one-line doc comment saying why they exist.

## 10. Git workflow (graded)

- Work on `main`. **One phase at a time. Stop at the end of the phase and wait for the user.**
- 3-6 small commits per phase, Conventional Commits: `type(scope): imperative message`, types `feat fix perf test refactor docs chore`.
- Each commit builds and passes analyze. Commit messages describe what and why, never "update" or "changes".
- End of phase: analyze + test, update the checklist below, commit it as `docs: mark Pn complete`, push.

## 11. Switching tools

Any tool starting work must: read this file, run `git log --oneline -15` and `git status`, and resume at the first unchecked item in section 12. Never redo completed phases or rewrite files outside the current phase unless fixing a bug.

## 12. Progress

- [x] **P0 Setup**: `flutter create .` (project name `trading_app`), folder skeleton, packages, `analysis_options.yaml` (flutter_lints), Inter font assets, `.gitignore`, copy design files, README stub
- [ ] **P1 Foundation**: `Money` + percent helpers + tests, INR formatters, theme from tokens, bottom-nav shell (Market, Watchlist, Holdings) with go_router
- [ ] **P2 Mock feed**: catalog, `Quote`, `MockFeed`, `PriceRepository`, `FeedConfig`, frame conflation, lifecycle pause, tests
- [ ] **P3 Market screen**: rows, tabular figures, flash, per-row rebuild, debug tick-rate sheet
- [ ] **P4 Portfolio core**: storage wrapper, wallet/holding/order models, `OrderExecutor`, repository, tests
- [ ] **P5 Ticket**: `TradeBloc`, live LTP and order value, inline validation, double-submit guard, confirmation screen
- [ ] **P6 Watchlists**: bloc, create/rename/delete, picker, reorder, remove, persistence, empty state, tap -> ticket
- [ ] **P7 Holdings**: bloc, rows with live P&L, summary, sort (default P&L desc, throttled re-sort), empty state, small orders list
- [ ] **P8 Hardening**: 50 ticks/sec profile-mode check, edge cases, corrupt storage, background/resume, analyze/test clean
- [ ] **P9 Ship**: final README, walkthrough video, fresh-clone test of `flutter pub get && flutter run`, public repo, submit

### If time runs short, cut in this order
1. Orders list screen (keep order history persisted).
2. Polish on the debug tick-rate sheet.
3. Optional tests beyond the required list.

Never cut: persistence, validation, money correctness, per-row rebuilds, README, video.
