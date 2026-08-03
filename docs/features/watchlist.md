# Feature: Watchlist

Users can create and manage multiple watchlists of stocks. Each row shows live prices that update in place. Watchlists persist across app restarts.

---

## User flow

1. Open the **Watchlist** tab
2. Create a watchlist (FAB or empty-state button)
3. Tap a watchlist to open its detail screen
4. Add stocks via the picker (only the 10 supported symbols)
5. Drag rows to reorder, swipe left to remove
6. Tap a row to open the Buy/Sell ticket pre-filled with that stock

---

## Capabilities

| Action | How |
|--------|-----|
| Create watchlist | FAB (+) or empty-state CTA |
| Rename watchlist | Long-press row or ⋮ menu on row |
| Delete watchlist | Long-press row or ⋮ menu on row |
| Add stock | Detail screen → playlist_add icon → picker |
| Reorder stocks | Long-press and drag |
| Remove stock | Swipe row left (Dismissible) |
| Open trade ticket | Tap any row |

---

## Data model

```dart
Watchlist {
  id: String          // UUID
  name: String
  orderedSymbols: List<String>  // ordered list of ticker symbols
}
```

Persisted in Hive as JSON under the key `watchlists_json`.

---

## Live price binding

Each row uses `QuoteStreamRow`, which subscribes to `watchQuote(symbol)` from the market feed. This means:

- Reordering does **not** swap prices between rows (rows are keyed by `ValueKey(symbol)`)
- Removing a row cancels its stream subscription — no wasted updates
- The same stock in two watchlists shows **identical** live prices

---

## State management

| Cubit | Responsibility |
|-------|----------------|
| `WatchlistsCubit` | CRUD for watchlists, add/remove/reorder symbols, persist to Hive |

**State:** `WatchlistsState` — list of watchlists + currently selected watchlist ID

---

## Key files

| File | Role |
|------|------|
| `lib/features/watchlist/presentation/cubit/watchlists_cubit.dart` | State + persistence logic |
| `lib/features/watchlist/presentation/pages/watchlist_pages.dart` | Home list + detail screen |
| `lib/features/watchlist/domain/entities/watchlist.dart` | Entity + JSON serialisation |
| `lib/features/watchlist/domain/repositories/watchlist_repository.dart` | Repository interface |

---

## Empty states

| Condition | UI |
|-----------|-----|
| No watchlists exist | "No watchlists yet" + Create button |
| Watchlist has no stocks | "Watchlist is empty" + Add stock button |

---

## How to verify

| Scenario | Expected result |
|----------|-----------------|
| Restart app | Previously saved watchlists and stocks restored |
| Reorder a stock | Live price stays bound to the correct symbol |
| Remove a stock | Row disappears; no further price updates for that row |
| Same stock in two lists | Both show identical live prices |
| Tap a row | Buy/Sell ticket opens with symbol pre-filled |
