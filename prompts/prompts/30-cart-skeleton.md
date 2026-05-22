# 30 — Cart Service Skeleton

Read AGENTS.md first and follow strictly.

## Feature
Cart service — Redis-backed, no SQL.

## Sub-Feature / Component
Service entry, Redis client only (no Postgres connection), chi router, health endpoints.

## Pre-requisites
- Completed: 05

## Implementation Steps
1. Scaffold `services/cart/`.
2. `cmd/main.go`:
   - Init observability.
   - Init Redis client only.
   - Mount middleware + health endpoints.
   - `/readyz` checks Redis PING.
3. Deploy: image to GHCR, run on the `cart` box (`10.0.1.13`) via cloud-init. No `fly.toml`.
4. Add to `go.work`.

## Files to Create / Modify
- `services/cart/cmd/main.go`
- `services/cart/Dockerfile`
- `services/cart/go.mod`

## Testing
- **Unit**: `/healthz` returns 200.
- **Manual**: `go run` boots; `/readyz` reflects Redis PING.

## Done When
- [ ] Service boots without Postgres.
- [ ] `/readyz` checks Redis only.
- [ ] No migrations directory (cart is Redis-only).
