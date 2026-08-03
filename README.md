# Stock Trader

A self-contained Flutter app that simulates a small trading terminal for 10 Indian stocks. There is no real backend — a mock market-data feed powers all live prices, watchlists, buy/sell tickets, and portfolio holdings.

## Quick start

```bash
flutter pub get
flutter run
```

No code generation, no `.env`, no Firebase, no native setup required.

---

## Build configurations (Debug / Release)

### Android

| Build | Application ID | App label | Notes |
|-------|----------------|-----------|-------|
| **Debug** | `com.stocktrader.stock_trader.debug` | Stock Trader Debug | Hot reload, stress mode enabled (`kDebugMode`) |
| **Release** | `com.stocktrader.stock_trader` | Stock Trader | Optimized; stress toggle hidden |

```bash
# Run
flutter run --debug -d android
flutter run --release -d android

# Build artifacts
flutter build apk --debug
flutter build apk --release
flutter build appbundle --release
```

Release signing: copy [`android/key.properties.example`](android/key.properties.example) to `android/key.properties` and add your keystore. Without it, release builds use the debug keystore for local testing only.

### iOS

| Build | Scheme (Xcode) | App label | Notes |
|-------|----------------|-----------|-------|
| **Debug** | `Runner-Debug` or `Runner` | Stock Trader Debug | Debugger attached |
| **Release** | `Runner-Release` or `Runner` | Stock Trader | No debugger; archive with Release |

```bash
# Run
flutter run --debug -d ios
flutter run --release -d ios

# Build (macOS + Xcode required)
flutter build ios --debug --no-codesign
flutter build ios --release --no-codesign
flutter build ipa --release
```

Display names are set in [`ios/Flutter/Debug.xcconfig`](ios/Flutter/Debug.xcconfig) and [`ios/Flutter/Release.xcconfig`](ios/Flutter/Release.xcconfig).

### VS Code / Cursor

Use **Run and Debug** with [`.vscode/launch.json`](.vscode/launch.json):

- Debug (Android) / Release (Android)
- Debug (iOS) / Release (iOS)

Build tasks are in [`.vscode/tasks.json`](.vscode/tasks.json) (APK, App Bundle, iOS, IPA).

---

## Features

| Tab | Feature | Docs |
|-----|---------|------|
| Watchlist | Multiple watchlists, drag reorder, live prices | [watchlist.md](docs/features/watchlist.md) |
| Market | Live prices for 10 stocks with gain/loss colours | [live-prices.md](docs/features/live-prices.md) |
| Portfolio | Holdings with live P&L, sortable list, summary | [holdings.md](docs/features/holdings.md) |
| Trade (pushed route) | Buy/sell ticket with validation + confirmation | [buy-sell-ticket.md](docs/features/buy-sell-ticket.md) |
| — | Mock market feed (single price source) | [market-feed.md](docs/features/market-feed.md) |

---

## Project architecture

The app follows **Clean Architecture** with a feature-first folder structure. Each feature is split into three layers:

```
Presentation  →  Cubits + Pages + Widgets
Domain        →  Entities + Repository interfaces + Services
Data          →  Repository implementations + Data sources
```

### Layer diagram

```
┌─────────────────────────────────────────────────────────┐
│                    Presentation                          │
│   Pages · Widgets · Cubits (flutter_bloc)               │
├─────────────────────────────────────────────────────────┤
│                      Domain                              │
│   Entities · Repository interfaces · TradingService     │
├─────────────────────────────────────────────────────────┤
│                       Data                               │
│   Repository impls · MockMarketFeed · Hive storage      │
└─────────────────────────────────────────────────────────┘
```

### Folder structure

```
lib/
├── main.dart                          # Entry point
├── app/
│   ├── app.dart                       # MaterialApp + theme
│   ├── router.dart                    # go_router shell + routes
│   └── di.dart                        # GetIt service locator
├── core/
│   ├── constants/                     # Stocks, tick rates, starting balance
│   ├── theme/                         # Material 3 theme, gain/loss colours
│   ├── utils/                         # Money formatting (Decimal + ₹)
│   └── errors/                        # Failure types
├── features/
│   ├── market_feed/                   # Mock tick feed (single price source)
│   ├── watchlist/                     # Watchlist CRUD + live rows
│   ├── live_prices/                   # Market overview screen
│   ├── order_ticket/                  # Buy/sell form + confirmation
│   ├── holdings/                      # Portfolio + live P&L
│   └── portfolio/                     # Shared persistence (wallet, holdings, orders)
└── shared/
    ├── widgets/                       # StockPriceCell, QuoteStreamRow, EmptyState
    └── cubit/                         # QuoteCubit (per-symbol)
```

### Dependency flow

```
Pages → Cubits → Repositories / Services → Data sources
                                              ├── MockMarketFeed (in-memory)
                                              └── Hive box (on-disk)
```

Features never import from each other's presentation layer. Shared code lives in `core/` and `shared/`.

---

## State management

The app uses **Cubit** from the `flutter_bloc` package. There is no BLoC event layer — Cubits expose methods that emit new states directly.

### Cubits overview

| Cubit | Scope | Responsibility |
|-------|-------|----------------|
| `FeedSettingsCubit` | App shell | Toggle normal / stress tick rate (debug only) |
| `WatchlistsCubit` | App shell | Watchlist CRUD, add/remove/reorder symbols |
| `HoldingsCubit` | App shell | Live P&L, sorting, aggregate summary |
| `OrderTicketCubit` | Trade route (per navigation) | Form state, validation, order submit |
| `QuoteCubit` | Per-symbol (optional) | Wraps `watchQuote` stream |

### Where Cubits are provided

```dart
AppShell (ShellRoute)
├── FeedSettingsCubit      // Market stress toggle (debug only)
├── WatchlistsCubit        // Watchlist tab
└── HoldingsCubit          // Portfolio tab

/trade/:symbol route
└── OrderTicketCubit       // Created per navigation, disposed on pop
```

### Live price updates without Cubits

Price rows (`QuoteStreamRow`) subscribe directly to `MarketFeedRepository.watchQuote(symbol)` via a throttled `StreamSubscription`. This avoids rebuilding parent widgets on every tick and is the primary performance strategy.

### State immutability

All states extend `Equatable` for value equality. This enables `buildWhen` guards and prevents unnecessary widget rebuilds.

---

## Local caching & persistence

All persistent data is stored locally using **Hive** (`hive` + `hive_flutter`). No cloud sync, no SQL.

### Storage setup

| Setting | Value |
|---------|-------|
| Engine | Hive (key-value, file-based) |
| Box name | `stock_trader_box` |
| Serialisation | JSON strings (no code generation) |
| Initialisation | `Hive.initFlutter()` in `setupDependencies()` |

### What is persisted

| Key | Data type | Written by | Default |
|-----|-----------|------------|---------|
| `wallet_balance` | `String` (Decimal) | `TradingService` on order | ₹1,00,000 |
| `holdings_json` | JSON array of `Holding` | `TradingService` on order | `[]` |
| `orders_json` | JSON array of `OrderRecord` | `TradingService` on order | `[]` |
| `watchlists_json` | JSON array of `Watchlist` | `WatchlistsCubit` on change | `[]` |

### Entity schemas

```dart
// Holding
{ symbol: String, quantity: String, avgCost: String }

// OrderRecord
{ id, symbol, side, quantity, fillPrice, totalValue, timestamp }

// Watchlist
{ id, name, orderedSymbols: [String] }
```

All monetary values are stored as Decimal strings to avoid floating-point drift.

### What is NOT persisted

| Data | Reason |
|------|--------|
| Live quotes / LTP | In-memory only; regenerated by mock feed on startup |
| Stress tick mode | Debug-only setting (`stressModeEnabled = kDebugMode`); hidden in release; resets on restart |
| Order ticket form state | Transient; scoped to navigation |

### Repository pattern

```
PortfolioRepository  ←  PortfolioLocalDataSource  ←  Hive box
WatchlistRepository  ←  WatchlistLocalDataSource  ←  Hive box
MarketFeedRepository ←  MarketFeedRepositoryImpl  ←  MockMarketFeed (in-memory)
```

Repositories are registered as singletons in `di.dart` via **GetIt**.

---

## Navigation

Built with **go_router**:

| Route | Screen |
|-------|--------|
| `/watchlist` | Watchlist home (shell tab) |
| `/market` | Live prices (shell tab, default) |
| `/portfolio` | Holdings (shell tab) |
| `/trade/:symbol?side=buy` | Buy/Sell ticket (pushed over shell) |

The shell uses a Material 3 `NavigationBar` with three tabs. Trade and confirmation routes use the root navigator so the bottom bar is hidden during order flow.

---

## Key packages

| Package | Purpose |
|---------|---------|
| `flutter_bloc` | Cubit state management |
| `equatable` | Value equality for states |
| `get_it` | Dependency injection (service locator) |
| `go_router` | Declarative routing + shell |
| `hive` / `hive_flutter` | Local key-value persistence |
| `decimal` | Precise money arithmetic |
| `intl` | ₹ currency formatting |
| `uuid` | Watchlist and order IDs |

---

## Tests

```bash
flutter test      # Unit tests (money, validation, feed)
flutter analyze   # Static analysis
```

| Test file | Covers |
|-----------|--------|
| `test/core/money_test.dart` | Weighted average, P&L percent |
| `test/features/order/validation_test.dart` | Quantity and balance guards |
| `test/features/holdings/holdings_cubit_test.dart` | Holdings reload, live tick batching, cost basis |
| `test/features/market_feed/feed_lifecycle_test.dart` | Feed ticks, stable streams, batching, staleness watchdog |

---

## Startup sequence

```
main()
  ├── WidgetsFlutterBinding.ensureInitialized()
  ├── setupDependencies()
  │     ├── Hive.initFlutter()
  │     ├── Open Hive box
  │     ├── Register repositories (GetIt)
  │     └── Start MockMarketFeed timer
  └── runApp(StockTraderApp)
        └── GoRouter → AppShell → active tab
```

---

## Documentation index

- [Market Feed](docs/features/market-feed.md) — mock tick engine, tick rates, API
- [Watchlist](docs/features/watchlist.md) — CRUD, reorder, live binding
- [Live Prices](docs/features/live-prices.md) — Market screen, throttled rows, performance
- [Buy/Sell Ticket](docs/features/buy-sell-ticket.md) — validation, execution, persistence
- [Holdings](docs/features/holdings.md) — live P&L, sorting, aggregate summary
