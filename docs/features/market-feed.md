# Feature: Mock Market Data Feed

The market feed is the **single source of truth** for all live prices in the app. Every screen that shows a stock price — Watchlist, Market, Buy/Sell ticket, and Portfolio — reads from this feed. There is no real backend.

---

## What it does

- Maintains the latest **Last Traded Price (LTP)** for all 10 supported stocks
- Emits price ticks continuously on a timer, simulating a live market stream
- Applies a small random walk on each tick (±0.05% to ±0.25%) so prices move realistically
- Exposes per-symbol streams so only the affected UI row rebuilds on each tick

---

## Supported stocks

| Symbol | Seed price (₹) |
|--------|----------------|
| RELIANCE | 2,450 |
| TCS | 3,800 |
| INFY | 1,650 |
| HDFCBANK | 1,580 |
| ICICIBANK | 1,120 |
| SBIN | 820 |
| ITC | 460 |
| LT | 3,400 |
| BHARTIARTL | 1,580 |
| AXISBANK | 1,180 |

---

## Tick rates

| Mode | Interval | Behaviour |
|------|----------|-----------|
| Normal | 200 ms | 1 random symbol updated per tick (~5 ticks/sec) |
| Stress (debug only) | 50 ms | All 10 symbols updated per tick (~20 ticks/sec) |

Stress mode is controlled by `AppConstants.stressModeEnabled` (defaults to `kDebugMode`). In release builds the speed toggle is hidden and stress mode cannot be enabled.

Toggle stress mode from the **speed icon** in the Market tab app bar (debug builds only). The setting is in-memory only and resets when the app restarts.

Stream notifications are **batched** (queued during a tick, flushed on the next microtask) so timer callbacks do not synchronously fan out to every UI listener — this prevents ANR when stress mode is toggled.

A **staleness watchdog** restarts the feed timer and republishes quotes if ticks stop (e.g. after backgrounding or OS timer suspension). App resume also calls `ensureRunning()` + `republishAllQuotes()`.

---

## Data model

Each quote contains:

| Field | Description |
|-------|-------------|
| `symbol` | Stock ticker |
| `ltp` | Last traded price |
| `previousClose` | Opening reference price (used to compute change) |
| `change` | `ltp - previousClose` (derived) |
| `changePercent` | `(change / previousClose) × 100` (derived) |

---

## Key files

| File | Role |
|------|------|
| `lib/features/market_feed/data/datasources/mock_market_feed.dart` | Timer, random walk, stream controllers |
| `lib/features/market_feed/data/repositories/market_feed_repository_impl.dart` | Repository wrapper |
| `lib/features/market_feed/domain/entities/quote.dart` | Quote entity |
| `lib/features/market_feed/domain/repositories/market_feed_repository.dart` | Repository interface |
| `lib/features/market_feed/presentation/cubit/feed_settings_cubit.dart` | Stress mode toggle state |

---

## API surface

```dart
// Global tick stream (symbol + new quote)
Stream<QuoteTick> get tickStream;

// Synchronous read for initial paint
Quote? getQuote(String symbol);

// Per-symbol stream — stable broadcast instance, replays latest on subscribe
Stream<Quote> watchQuote(String symbol);

// All current quotes
List<Quote> getAllQuotes();

// Restart tick timer (safe to call on resume)
void ensureRunning();

// Push current quotes to all listeners (resume / staleness recovery)
void republishAllQuotes();

// Debug: toggle stress tick rate (no-op when stressModeEnabled is false)
void setStressMode(bool enabled);
```

---

## How to verify

1. Open the **Market** tab — all 10 rows should update continuously
2. Add the same stock to two different watchlists — both rows show **identical** prices
3. Toggle stress mode (speed icon, debug builds) — updates should accelerate without ANR or UI freeze
4. Navigate away from Market and return — prices should be current, not stale or blank
5. Leave Market open for several minutes — prices should keep updating (watchdog + stable streams)

---

## Design decisions

- **No per-feature price cache** — prevents drift between screens
- **Stable per-symbol broadcast streams** — `watchQuote()` returns the same stream instance; new listeners receive the latest quote immediately
- **Batched stream delivery** — tick updates queue in memory and flush asynchronously to avoid blocking the UI thread
- **Per-symbol streams** — avoids rebuilding entire lists on every tick
- **Decimal arithmetic** — prices stored as `Decimal`, never `double`
- **Singleton via GetIt** — one feed instance for the app lifetime
