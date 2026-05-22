# 40 — Order Service Skeleton

Read AGENTS.md first and follow strictly.

## Feature
Order service — checkout, payments, lifecycle.

## Sub-Feature / Component
Service entry, Postgres + Redis (for idempotency) + RabbitMQ + Razorpay clients, chi router, health endpoints, migrations dir.

## Pre-requisites
- Completed: 05, 21 (pattern)

## Implementation Steps
1. Scaffold `services/order/`.
2. `cmd/main.go`:
   - Init observability.
   - Postgres pool, Redis client (for idempotency keys), RabbitMQ publisher, Razorpay client (`razorpay/razorpay-go`).
   - Mount middleware + health endpoints.
   - Boot outbox publisher.
3. Add HTTP clients for Inventory + Cart (internal calls via gateway-skip — direct service URL).
4. Deploy: image to GHCR, run on the `order` box (`10.0.1.14`) via cloud-init. Always-on while the fleet is up. No `fly.toml`.

## Files to Create / Modify
- `services/order/cmd/main.go`
- `services/order/Dockerfile`
- `services/order/go.mod`
- `services/order/internal/{handler,service,repository,model,client,worker}/.gitkeep`
- `services/order/migrations/.gitkeep`

## Testing
- **Manual**: boots; `/readyz` reflects all deps incl. Razorpay HTTP ping.

## Done When
- [ ] Service compiles + boots.
- [ ] All clients init.
- [ ] Razorpay test keys load from env.
- [ ] No live Razorpay traffic yet.
