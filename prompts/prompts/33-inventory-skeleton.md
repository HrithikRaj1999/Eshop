# 33 — Inventory Service Skeleton

Read AGENTS.md first and follow strictly.

## Feature
Inventory service — stock and reservations.

## Sub-Feature / Component
Service entry, Postgres + RabbitMQ clients, chi router, health endpoints, migrations dir.

## Pre-requisites
- Completed: 05, 21 (catalog pattern)

## Implementation Steps
1. Scaffold `services/inventory/`.
2. `cmd/main.go`:
   - Postgres pool, RabbitMQ publisher (consumer for `order.created` event added in prompt 37).
3. Deploy: image to GHCR, run on the `inventory` box (`10.0.1.15`) via cloud-init. No `fly.toml`.
4. Add to `go.work`.

## Files to Create / Modify
- `services/inventory/cmd/main.go`
- `services/inventory/Dockerfile`
- `services/inventory/go.mod`
- `services/inventory/internal/{handler,service,repository,model}/.gitkeep`
- `services/inventory/migrations/.gitkeep`

## Testing
- **Manual**: boots cleanly; `/readyz` reflects PG + RabbitMQ.

## Done When
- [ ] Service compiles.
- [ ] Boots without errors.
- [ ] `/readyz` accurate.
