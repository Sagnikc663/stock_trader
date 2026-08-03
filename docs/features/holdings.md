# Feature: Holdings (Portfolio)

Portfolio view showing all currently held stocks with live P&L. Aggregate summary at the top. Holdings persist across app restarts.

---

## User flow

1. Open the **Portfolio** tab
2. Review the summary card (total invested, current value, total P&L)
3. Browse holdings sorted by P&L (default), symbol, or current value
4. Tap the sort icon to change sort field / direction
5. Tap a row to open the Buy/Sell ticket pre-filled for that stock
6. If no holdings exist, an empty state links to the Market tab

---

## Summary card

| Metric | Formula |
|--------|---------|
| Total invested | Σ (quantity × avg cost) |
| Current value | Σ (quantity × LTP) |
| Total P&L (₹) | current value − total invested |
| Total P&L (%) | (total P&L / total invested) × 100 |

The summary is computed from the **same in-memory list** as the rows — it always equals the sum of individual rows.

---

## Holding row fields

| Field | Source |
|-------|--------|
| Symbol | Holding entity |
| Quantity | Holding entity |
| Avg cost | Holding entity |
| LTP | Live from market feed |
| Current value | `qty × LTP` (derived, live) |
| P&L (₹) | `current value − invested` (derived, live) |
| P&L (%) | `(P&L / invested) × 100` (derived, live) |

P&L values are coloured green (gain) or red (loss).

---

## Sorting

| Sort field | Default direction |
|------------|-------------------|
| P&L | Descending (best performers first) |
| Symbol | Ascending |
| Current value | Descending |

Tap the same sort field again to reverse direction. The list re-sorts live as prices tick — a row crossing from loss to gain will move in the list automatically.

---

## Live updates

- `HoldingsCubit` listens to the global tick stream
- On each tick, only the matching holding row is updated with the new quote
- P&L is recalculated from derived getters — no disk reload on every tick
- When navigating to the Portfolio tab, `reload()` is called to pick up new holdings from recent trades

---

## State management

| Cubit | Responsibility |
|-------|----------------|
| `HoldingsCubit` | Load holdings, listen to ticks, re-sort, compute aggregate summary |

**State:** `HoldingsState` — sorted list of `HoldingView` (holding + live quote), `PortfolioSummary`, sort field and direction

---

## Persistence

Holdings are stored in Hive under `holdings_json`. They are written by `TradingService` on successful order submit and read by `HoldingsCubit` on load.

```dart
Holding {
  symbol: String
  quantity: Decimal
  avgCost: Decimal
}
```

A holding is **removed** when a Sell order reduces quantity to zero.

---

## Key files

| File | Role |
|------|------|
| `lib/features/holdings/presentation/cubit/holdings_cubit.dart` | Live P&L, sorting, summary |
| `lib/features/holdings/presentation/pages/holdings_page.dart` | Portfolio UI |
| `lib/features/portfolio/domain/entities/portfolio_entities.dart` | Holding + OrderRecord entities |
| `lib/features/order_ticket/domain/services/trading_service.dart` | Creates/updates/removes holdings |

---

## Empty state

When no holdings exist:

> **No holdings yet**
> Buy stocks from the Market tab to build your portfolio.
> [Go to Market]

---

## How to verify

| Scenario | Expected result |
|----------|-----------------|
| Buy order placed | Holding appears (or existing row qty + avg cost updated) |
| Sell to zero quantity | Holding row removed |
| Price ticks | P&L updates without reloading from disk |
| App resume / background | Holdings resync from feed (`reload` + tick stream resubscribe) |
| Sort by P&L | Order updates as prices move |
| Summary card | Always equals sum of individual rows |
| 10 holdings + stress ticks | Scroll and updates remain smooth |
| Restart app | Holdings restored from Hive |

---

## Example

```
Holding: TCS × 10 @ avg ₹3,800
LTP ticks to ₹3,850

  Invested:      ₹38,000
  Current value: ₹38,500
  P&L:           +₹500 (+1.32%)
```
