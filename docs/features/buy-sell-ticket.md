# Feature: Buy / Sell Ticket

A form to place a simulated market buy or sell order. Orders execute at the current LTP at the moment of submission. Wallet balance and holdings are validated before submit.

---

## User flow

1. Open from Watchlist row tap, Market row tap, or Portfolio row tap
2. Choose **Buy** or **Sell** side
3. Enter quantity (positive whole number only)
4. Review live LTP and computed order value (updates in real time)
5. Tap **Submit order**
6. On success → Order Confirmation screen with fill summary
7. Tap **Done** to return to the main tabs

**Route:** `/trade/:symbol?side=buy` (or `side=sell`)

---

## Form fields

| Field | Behaviour |
|-------|-----------|
| Side toggle | Buy / Sell segmented button |
| Last traded price | Live-updating from market feed |
| Available balance | Shown for Buy orders (starts at ₹1,00,000) |
| Quantity held | Shown for Sell orders |
| Quantity input | Digits only; no fractions, zero, or negatives |
| Order value | `quantity × LTP` — recalculated on every tick and keystroke |

---

## Validation rules

| Rule | Error message |
|------|---------------|
| Quantity empty | "Quantity is required" |
| Non-integer / zero / negative | "Enter a positive whole number" |
| Buy: order value > balance | "Insufficient balance" |
| Sell: quantity > held | "Insufficient quantity held" |

Submit button is disabled until all validations pass.

---

## Order execution flow

```
Submit tapped
    │
    ▼
Read current LTP from feed (not cached cubit value)
    │
    ▼
Compute fillPrice = LTP, total = qty × LTP
    │
    ├── BUY ──► Deduct wallet
    │           Upsert holding (weighted avg cost)
    │
    └── SELL ─► Credit wallet
                Reduce holding qty (remove if qty → 0)
    │
    ▼
Append to order history (Hive)
    │
    ▼
Navigate to Confirmation screen
```

### Weighted average cost (on Buy)

```
newAvg = (oldQty × oldAvg + buyQty × fillPrice) / (oldQty + buyQty)
```

All arithmetic uses the `decimal` package — no floating-point drift.

---

## State management

| Cubit | Responsibility |
|-------|----------------|
| `OrderTicketCubit` | Side, quantity, live quote, validation, submit |

**State:** `OrderTicketState` — symbol, side, quantity text, live quote, wallet balance, held quantity, submit status, errors

The cubit is created per navigation (scoped to the trade route) and disposed when the screen closes.

---

## Persistence (on successful submit)

| Data | Storage key | Change |
|------|-------------|--------|
| Wallet balance | `wallet_balance` | Decreased (Buy) or increased (Sell) |
| Holdings | `holdings_json` | Created, updated, or removed |
| Order history | `orders_json` | New record appended |

---

## Key files

| File | Role |
|------|------|
| `lib/features/order_ticket/presentation/cubit/order_ticket_cubit.dart` | Form state + validation |
| `lib/features/order_ticket/presentation/pages/order_ticket_page.dart` | Trade form UI |
| `lib/features/order_ticket/presentation/pages/order_confirmation_page.dart` | Fill summary |
| `lib/features/order_ticket/domain/services/trading_service.dart` | Order execution + persistence |

---

## How to verify

| Scenario | Expected result |
|----------|-----------------|
| LTP changes while form is open | Displayed price and order value update live |
| Order value > balance (Buy) | Submit blocked with inline error |
| Successful Buy | Wallet decreases; holding created or avg cost updated |
| Sell qty > held | Submit blocked with inline error |
| Fractional / zero / negative qty | Validation prevents submit |
| Decimal prices | No visible floating-point drift in displayed amounts |
| Restart app | Wallet, holdings, and order history persist |

---

## Example

```
Buy 10 × TCS at LTP ₹3,800
  Order value: ₹38,000
  Wallet before: ₹1,00,000
  Wallet after:  ₹62,000
  Holding: TCS × 10 @ avg ₹3,800
```
