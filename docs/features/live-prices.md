# Feature: Live Prices (Market)

A continuously updating market overview showing live prices for all 10 stocks. This screen is also the primary place to stress-test the mock feed (debug builds only).

---

## User flow

1. Open the **Market** tab (default landing screen)
2. All 10 stocks are listed with symbol, LTP, change, and change %
3. Gain/loss colours on change and change % columns (green up, red down)
4. Tap any row to open the Buy/Sell ticket
5. Tap the **speed icon** in the app bar to toggle stress tick rate (debug builds only; hidden in release)

---

## UI layout

```
┌─────────────────────────────────────────────┐
│ Market                            [⚡ speed] │  ← speed icon: debug only
├──────────┬─────────┬─────────┬─────────────┤
│ Symbol   │     LTP │     Chg │        Chg% │
├──────────┼─────────┼─────────┼─────────────┤
│ RELIANCE │ ₹2,451  │  +₹1.00 │      +0.04% │
│ TCS      │ ₹3,802  │  -₹2.00 │      -0.05% │
│ ...      │         │         │             │
└──────────┴─────────┴─────────┴─────────────┘
```

---

## Update behaviour

- Each row is an independent `QuoteStreamRow` with a single `StreamSubscription` to `watchQuote(symbol)`
- Rows throttle UI updates to 250 ms when LTP changes (reduces rebuild churn)
- `getQuote()` fallback in build keeps prices visible if cached state is briefly stale
- Only the row whose symbol ticked rebuilds — other rows are untouched
- Rows are wrapped in `RepaintBoundary` to isolate repaints

---

## Performance strategy

| Technique | Purpose |
|-----------|---------|
| `ListView.builder` | Lazy rendering; only visible rows built |
| Direct stream subscription (not parent `StreamBuilder`) | Selective rebuilds per tick |
| 250 ms row throttle | Limits `setState` frequency under fast ticks |
| Stable `watchQuote` streams | One broadcast stream per symbol; no resubscribe churn |
| Batched feed publishes | Timer callback queues updates; streams flush on microtask |
| `RepaintBoundary` | Isolates row repaints |
| `ValueKey(symbol)` | Stable identity across rebuilds |
| No parent-level `setState` on tick | Entire list never rebuilds |

---

## State management

| Cubit | Responsibility |
|-------|----------------|
| `FeedSettingsCubit` | Toggles normal vs stress tick rate (debug only) |

The price rows themselves do **not** use a Cubit — they subscribe directly to the feed stream for maximum granularity.

---

## Key files

| File | Role |
|------|------|
| `lib/features/live_prices/presentation/pages/live_prices_page.dart` | Market screen |
| `lib/shared/widgets/stock_price_cell.dart` | Reusable price row + `QuoteStreamRow` |
| `lib/features/market_feed/presentation/cubit/feed_settings_cubit.dart` | Stress mode toggle |
| `lib/core/constants/app_constants.dart` | Tick rates, `stressModeEnabled` flag |

---

## How to verify

| Scenario | Expected result |
|----------|-----------------|
| Prices update | Only the affected row changes |
| Scroll while ticking | List scrolls smoothly; updates continue |
| Enable stress mode (debug) | ~20 ticks/sec; UI remains responsive, no ANR |
| Price moves up | Change columns show green; down → red |
| Navigate away and back | Prices are current, not stale or blank |
| Leave Market open (foreground) | Prices keep updating; no empty rows |

---

## Stress testing tips (debug builds)

1. Open Market tab
2. Tap the speed icon (turns orange when active)
3. Toggle stress on/off repeatedly — confirm no ANR
4. Open Flutter DevTools → Performance tab
5. Confirm frame rate stays near 60 fps
6. If jank appears, check that no whole-list rebuild is happening (use DevTools widget rebuild tracker)

Stress mode is disabled in release builds via `AppConstants.stressModeEnabled = kDebugMode`.
