# 16 — Identity Service Skeleton

Read AGENTS.md first and follow strictly.

## Feature
Identity service — user profile management beyond Supabase Auth.

## Sub-Feature / Component
Service entry, chi router, middleware, health/readiness, Supabase client (service-role for admin endpoints), migrations directory.

## Pre-requisites
- Completed: 05, 10 (gateway pattern)

## Implementation Steps
1. Create `services/identity/` mirroring the gateway layout.
2. `cmd/main.go`:
   - Init observability.
   - Init `pgxpool.Pool` connection to Supabase Postgres.
   - Init RabbitMQ publisher (`pkg/events.Publisher`).
   - Mount `/healthz`, `/readyz`, `/metrics`.
   - Mount middleware: RequestID, Tracer, Logger, Recover, Metrics.
   - Read `X-User-ID`, `X-User-Role` headers (injected by gateway) into ctx — no JWT verify here (already done at gateway).
3. Create empty `internal/handler/`, `internal/service/`, `internal/repository/`, `internal/model/`, `migrations/`.
4. Dockerfile. Deploy: image to GHCR, run on the `identity` box (`10.0.1.11`) via cloud-init. No `fly.toml`.

## Files to Create / Modify
- `services/identity/cmd/main.go`
- `services/identity/internal/{handler,service,repository,model}/.gitkeep`
- `services/identity/migrations/.gitkeep`
- `services/identity/Dockerfile`
- `services/identity/go.mod`
- `go.work` (add)

## Testing
- **Unit**: `/healthz` returns 200.
- **Manual**: `go run ./services/identity` boots cleanly; `/readyz` checks DB + RabbitMQ.

## Done When
- [ ] Service compiles + boots.
- [ ] `/readyz` reflects DB + RabbitMQ reachability.
- [ ] Logs JSON with `service=identity` field.
- [ ] No JWT verify code (gateway responsibility).
