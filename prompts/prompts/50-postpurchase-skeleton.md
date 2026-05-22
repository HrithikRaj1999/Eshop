# 50 — Post-Purchase Service Skeleton

Read AGENTS.md first and follow strictly.

## Feature
Returns, replacements, refunds service.

## Sub-Feature / Component
Service entry, Postgres + Razorpay (for refund API) + RabbitMQ clients, chi router, health, migrations dir.

## Pre-requisites
- Completed: 40 (order pattern)

## Implementation Steps
1. Scaffold `services/postpurchase/`.
2. `cmd/main.go` — pool, RMQ publisher, Razorpay client, outbox worker.
3. Deploy: image to GHCR, run on the `postpurchase` box (`10.0.1.16`) via cloud-init. No `fly.toml`.
4. Add to `go.work`.

## Files to Create / Modify
- `services/postpurchase/cmd/main.go`
- `services/postpurchase/Dockerfile`
- `services/postpurchase/go.mod`
- `services/postpurchase/internal/{handler,service,repository,model}/.gitkeep`
- `services/postpurchase/migrations/.gitkeep`

## Testing
- **Manual**: boots; `/readyz` ok.

## Done When
- [ ] Service compiles + boots.
- [ ] Razorpay key loaded.
