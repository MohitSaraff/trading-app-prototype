# Trading App Prototype

A Flutter trading app prototype with four features: watchlists, a live mock price feed, a buy/sell order ticket, and holdings with live P&L. There is no backend; every price comes from an in-app mock market feed.

## Run

Requires Flutter (stable channel).

```sh
flutter pub get && flutter run
```

Runs on Android, iOS and web (`flutter run -d chrome`). No other setup is needed.

```sh
flutter test      # unit + widget tests
flutter analyze
```

## Features

| Feature | What it does |
| --- | --- |
| Watchlist | Multiple lists: create, rename, delete. Add stocks from a picker, drag to reorder, swipe to remove (with undo). Persisted across restarts. Tap a row to open the ticket. |
| Live prices | Symbol, LTP, change and change % for 20 NSE stocks (the 10 required plus 10 more), with a green/red flash on every tick. |
| Buy/Sell ticket | Market orders at the LTP at the moment of submission. Inline validation for balance, quantity held, and fractional, zero or negative quantities. Confirmation screen and persisted order history. |
| Holdings | Qty, average cost, LTP, current value, P&L (rupees and %), all live. Sort by P&L (default, descending), symbol or value. Invested, current and total P&L summary. |

The wallet starts at Rs 10,00,000.

### Feed controls (stress testing)

The tune icon in the app bar opens the feed settings: tick rate from 0.5 to 50 ticks per second per stock, pause/resume, a measured tick counter, and a portfolio reset.

## Architecture

```
lib/
  core/        Money (integer paise), theme
  data/        stock universe, key-value persistence
  feed/        MarketFeed interface, MockMarketFeed, Quote
  features/
    watchlist/ portfolio/ ticket/ holdings/ market/ orders/ settings/
  widgets/     live quote cells, shared rows, empty state
  providers.dart, app.dart, main.dart
```

- **State:** Riverpod. Controllers (`WatchlistsController`, `PortfolioController`) own state and persistence; screens only render and dispatch.
- **Single price source:** one `MockMarketFeed` instance for the whole app, behind the `MarketFeed` interface so a real feed can replace it.
- **Realtime under load:** each price cell subscribes to its own symbol's `ValueListenable`, so a tick repaints only that cell. The feed coalesces ticks to at most one notification per stock per frame, so 50 ticks/sec costs no more UI work than 60 fps. Holdings totals and sort order listen to one per-frame batch signal, and the list rebuilds only when the order actually changes.
- **Money:** all amounts are integer paise in a `Money` type. No floating point is used for prices, order values, average cost or P&L.
- **Persistence:** JSON in `shared_preferences`. Corrupt or outdated data is dropped rather than crashing startup.

## Tests

63 tests cover money arithmetic, the feed (rate, circuit limits, notification coalescing), order validation, portfolio accounting, watchlist persistence, and widget-level flows for each of the spec's scenarios.
