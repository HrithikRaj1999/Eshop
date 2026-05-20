# 45 — Order History + Detail Endpoints

Read AGENTS.md first and follow strictly.

## Feature
Buyer and merchant read APIs for orders.

## Sub-Feature / Component
`GET /orders` (buyer own), `GET /orders/:id` (buyer own detail), `GET /orders/merchant` (merchant orders containing own products), `GET /admin/orders` (admin all).

## Pre-requisites
- Completed: 42

## Implementation Steps
1. `repository/order_read.go`:
   - `ListByBuyer(ctx, buyerID, page, size, statusFilter)`.
   - `GetByID(ctx, orderID, viewer)` — joins items + payment + tracking.
   - `ListByMerchant(ctx, merchantID, ...)` — joins via `order_items.merchant_id`.
   - `ListAll(ctx, filters)` for admin.
2. Repo enforces viewer scoping (defence-in-depth alongside RLS).
3. `handler/order_read.go`: standard pagination, JSON envelope.
4. Cache merchant order list in Redis for 30s (high refresh).

## Files to Create / Modify
- `services/order/internal/repository/order_read.go`
- `services/order/internal/handler/order_read.go`
- `services/order/cmd/main.go`

## Testing
- **Unit**: scoping — buyer A cannot fetch buyer B's order even with correct ID (returns 404, not 403, to avoid leaking existence).
- **Integration**: create 3 orders for buyer A, 2 for B → A sees only own.
- **Manual**: list, detail, merchant filter.

## Done When
- [ ] Buyer sees own orders only.
- [ ] Merchant sees orders containing own products.
- [ ] Admin sees all with filters.
- [ ] Order detail includes items + payment + tracking.
- [ ] Pagination correct.
