# 37 — Inventory Deduct on Payment Captured

Read AGENTS.md first and follow strictly.

## Feature
Confirm reservation → permanently deduct stock when payment captured.

## Sub-Feature / Component
`POST /inventory/deduct` endpoint (called by Order on payment success) + RabbitMQ consumer for `order.created` as backup path.

## Pre-requisites
- Completed: 36

## Implementation Steps
1. `repository/deduct.go`:
   - `Deduct(ctx, orderID)`:
     - `BEGIN; SELECT * FROM stock_reservations WHERE order_id=$1 AND status='active' FOR UPDATE;`
     - For each: `UPDATE stock SET qty_available = qty_available - r.qty, qty_reserved = qty_reserved - r.qty; UPDATE reservation SET status='confirmed';`
     - `COMMIT;`
2. Idempotency: track processed orders in Redis set `inventory:processed:{orderId}` with 24h TTL.
3. `handler/deduct.go`: `POST /inventory/deduct` (body: `{orderId}`).
4. `consumer/order_created.go`: subscribes to `events` exchange with binding `order.created`; calls Deduct as fallback if HTTP path failed.
5. Audit on deduct.

## Files to Create / Modify
- `services/inventory/internal/repository/deduct.go`
- `services/inventory/internal/handler/deduct.go`
- `services/inventory/internal/consumer/order_created.go`
- `services/inventory/cmd/main.go` (start consumer)

## Testing
- **Unit**: idempotent — calling deduct twice for same order is a no-op the second time.
- **Integration**: reserve → deduct → stock decremented exactly once.
- **Manual**: simulate webhook → deduct → check `qty_available` decreased.

## Done When
- [ ] Deduct atomic across multiple items.
- [ ] Idempotent under retry.
- [ ] Both HTTP and event paths converge to same state.
- [ ] `qty_reserved` correctly reduced.
