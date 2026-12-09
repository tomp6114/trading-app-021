# Trading App (Flutter)

A simulated NSE equities trading app built for the 021 Trade Flutter assignment. It has four features: watchlists, live prices, a Buy/Sell ticket and holdings, all driven by a mock market-data feed. There is no backend.

> Status: in progress. Sections marked _(to be completed)_ are filled in as phases are finished.

## Run

Requirements: Flutter (stable channel).

```bash
flutter pub get
flutter run
```

To check performance, run in profile mode: `flutter run --profile`.

## Features

- **Watchlist:** multiple lists (create, rename, delete), stock picker, drag to reorder, remove, saved across restarts. _(to be completed)_
- **Live prices:** 10 NSE stocks with LTP, change, change %, and a green/red flash on update. Configurable tick rate. _(to be completed)_
- **Buy/Sell ticket:** market orders at the live price, balance and holding checks, inline validation, confirmation screen. _(to be completed)_
- **Holdings:** live P&L per holding and in total, sortable, saved across restarts. _(to be completed)_

## Design decisions

### Architecture
Feature-first folders with light layering (presentation, domain, data). BLoC handles user actions and persisted state (watchlists, trading, holdings). _(to be completed)_

### Realtime behaviour
One app-wide mock feed is the only source of prices. Updates are batched once per frame, and every row listens only to its own stock, so a tick rebuilds only the affected row. _(to be completed)_

### Money handling
All money is stored as integer paise, and percentages as basis points. No floating point is used in calculations. Average cost is derived from the total invested amount. Formatting happens only at the display layer. _(to be completed)_

### Errors and edge cases
_(to be completed)_

### Dense data UI
Tabular figures, right-aligned numbers, sign and arrow on every change (not colour alone), compact rows. _(to be completed)_

## Project structure

_(to be completed)_

## Tests

```bash
flutter test
```

## Walkthrough video

_(link to be added)_

## Known limitations

_(to be completed)_
