# 42 — Order Checkout Flow

Read AGENTS.md first and follow strictly.

## Feature
Buyer checkout — validate cart → snapshot prices → reserve inventory → create Razorpay order → return payment params.

## Idempotency
**Required**: client MUST send `X-Idempotency-Key` header (UUID v4). Three-state gate (handles the in-flight race, not just completed retries):
1. `SET idem:checkout:{key} "PROCESSING" NX EX 3600`. If it succeeds (key was absent) → this is the first request; proceed.
2. If SETNX fails, `GET` the key:
   - Value `"PROCESSING"` → a concurrent request is mid-checkout. Return `409 {"error":"checkout in progress"}` so the client backs off rather than double-charging.
   - Value is a response JSON → completed before. Return it with `200` + `X-Idempotency-Replayed: true`.
3. On checkout completion, overwrite the key with the full response JSON (`SET idem:checkout:{key} <json> EX 3600`, no NX). On checkout failure, `DEL` the key so the client can retry cleanly.

This prevents duplicate charges from both timed-out retries AND concurrent double-submits.

## Sub-Feature / Component
`POST /orders/checkout` handler orchestrating Cart, Catalog, Inventory, Razorpay calls within a Postgres transaction.

## Pre-requisites
- Completed: 32, 36, 41

## Implementation Steps
1. `model/checkout.go`: `CheckoutRequest` (shipping_address, idempotency_key from header), `CheckoutResponse` (orderId, razorpay_order_id, amount_paise, key_id, idempotency_key).
2. `handler/checkout.go` (idempotency gate — runs first in handler, per the 3-state gate above):
   - Read `X-Idempotency-Key` from request header. If missing → 400 `{"error": "X-Idempotency-Key required"}`.
   - Validate UUID v4 format.
   - `SET idem:checkout:{key} "PROCESSING" NX EX 3600`. If it fails, `GET` the key: `"PROCESSING"` → 409 in-progress; JSON value → 200 + `X-Idempotency-Replayed: true`.
   - If SETNX succeeded, proceed to checkout service. On success, overwrite key with response JSON (`SET ... EX 3600`). On failure, `DEL` the key.
3. `client/cart.go`: HTTP GET `/cart` (returns items).
4. `client/catalog.go`: bulk `GET /products?ids=...` for current prices.
5. `client/inventory.go`: `POST /inventory/reserve` with order items.
6. `client/razorpay.go`: `CreateOrder(amount, receipt)` returns `{id, amount}`.
7. `service/checkout.go`:
   - Begin tx.
   - Fetch cart from Cart Service. If empty → 400.
   - Fetch product prices/titles from Catalog (snapshot).
   - Compute totals.
   - Insert `orders` row (status='pending').
   - Insert `order_items`.
   - Call `inventory.Reserve` — if fails (insufficient stock), abort tx, return 409.
   - Call `razorpay.CreateOrder`.
   - Update `orders.razorpay_order_id`.
   - Insert outbox event `order.placed` (NOT `order.created` — that's after payment).
   - Commit.
   - Return payment params.
8. Audit emit.

## Files to Create / Modify
- `services/order/internal/model/checkout.go`
- `services/order/internal/client/{cart,catalog,inventory,razorpay}.go`
- `services/order/internal/service/checkout.go`
- `services/order/internal/handler/checkout.go`
- `services/order/cmd/main.go`

## Testing
- **Unit**: each failure mode (empty cart, insufficient stock, razorpay 5xx).
- **Idempotency**: same `X-Idempotency-Key` sent twice → second request returns 200 with `X-Idempotency-Replayed: true`, no duplicate order.
- **Integration**: full happy path with all services running locally.
- **Manual**:
  - Add 2 items to cart.
  - `POST /orders/checkout` with `X-Idempotency-Key: <uuid>` → returns Razorpay params.
  - Repeat same request → returns identical response with replayed header.
  - Verify only one order row exists.
  - Verify inventory reservations exist with `expires_at`.

## Done When
- [ ] Happy path works.
- [ ] `X-Idempotency-Key` required; 400 if missing.
- [ ] Duplicate idempotency key returns cached response (no duplicate order/charge).
- [ ] Idempotency keys expire from Redis after 1 hour.
- [ ] Insufficient stock returns 409 + rolls back DB.
- [ ] Razorpay failure rolls back DB + releases reservations.
- [ ] Audit emit captures actor + items.
- [ ] Span chain visible in Jaeger: gateway → order → cart → catalog → inventory → razorpay.
