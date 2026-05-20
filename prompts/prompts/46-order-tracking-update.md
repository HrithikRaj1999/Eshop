# 46 — Merchant Tracking Update

Read AGENTS.md first and follow strictly.

## Feature
Merchant adds shipment tracking number + provider; publishes `order.shipped`.

## Sub-Feature / Component
`PUT /orders/:id/tracking` body `{provider, tracking_number}`; merchant ownership check; outbox publish.

## Pre-requisites
- Completed: 45

## Implementation Steps
1. `service/tracking.go`:
   - Verify merchant has at least one item in order.
   - Insert/update `shipment_tracking` row.
   - Update `orders.status='shipped'`, `shipped_at=now()`.
   - Enqueue outbox `order.shipped` event with tracking info.
   - Audit emit.
2. `handler/tracking.go`: validate provider in allowlist (`Delhivery`, `BlueDart`, `IndiaPost`, `Shiprocket`, `Other`).
3. Optional: `GET /orders/:id/track` proxies to provider API if configured (Shiprocket has free tier API).

## Files to Create / Modify
- `services/order/internal/service/tracking.go`
- `services/order/internal/handler/tracking.go`
- `services/order/cmd/main.go`

## Testing
- **Unit**: non-merchant cannot update; valid input updates row.
- **Integration**: PUT → `order.shipped` in RabbitMQ + status updated.
- **Manual**: merchant inputs tracking → buyer GET shows tracking number.

## Done When
- [ ] Merchant ownership enforced.
- [ ] `order.shipped` event published.
- [ ] Provider allowlist enforced.
- [ ] Status transition logged in audit.
