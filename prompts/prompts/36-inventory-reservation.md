# 36 — Inventory Reservation Pattern

Read AGENTS.md first and follow strictly.

## Feature
Atomic stock reservation to prevent overselling during checkout.

## Sub-Feature / Component
`POST /inventory/reserve` + `POST /inventory/release` using `SELECT ... FOR UPDATE` Postgres row locks; reservation TTL 15 minutes; background job releases expired reservations.

## Pre-requisites
- Completed: 35

## Implementation Steps
1. `repository/reservation.go`:
   - `Reserve(ctx, tx, productID, orderID, qty)`:
     - `BEGIN; SELECT qty_available FROM stock WHERE product_id = $1 FOR UPDATE;`
     - If `qty_available - qty_reserved < qty` → return `ErrInsufficientStock`.
     - `UPDATE stock SET qty_reserved = qty_reserved + $2 WHERE product_id = $1;`
     - `INSERT INTO stock_reservations (product_id, order_id, qty, expires_at, status) VALUES (..., now()+interval '15 minutes', 'active');`
     - `COMMIT;`
   - `Release(ctx, orderID)`:
     - For each active reservation by order: `UPDATE stock_reservations SET status='released'; UPDATE stock SET qty_reserved = qty_reserved - reservation.qty;`
2. `service/reservation.go`: reserve all items in one transaction; rollback all on any failure (atomic checkout).
3. `handler/reservation.go`: `POST /inventory/reserve` (body: `{orderId, items:[{productId, qty}]}`), `POST /inventory/release` (body: `{orderId}`).
4. `worker/expiry.go`: background goroutine; every 30s, find `status=active AND expires_at < now()`, mark expired, release qty.
5. Audit emit on reserve/release/expire.

## Files to Create / Modify
- `services/inventory/internal/repository/reservation.go`
- `services/inventory/internal/service/reservation.go`
- `services/inventory/internal/handler/reservation.go`
- `services/inventory/internal/worker/expiry.go`
- `services/inventory/cmd/main.go`

## Testing
- **Unit**: insufficient stock returns error; concurrent reserves serialised by `FOR UPDATE`.
- **Integration**: 2 concurrent reservations for same product (only enough stock for 1) → exactly 1 succeeds.
- **Manual**: reserve 5 units; wait 16 min; expiry worker releases.

## Done When
- [ ] No oversell under concurrency (write integration test with goroutines).
- [ ] Reservation expires after 15 min.
- [ ] Release reverses correctly.
- [ ] Audit trail per reservation lifecycle.
