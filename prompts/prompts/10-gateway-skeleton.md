# 10 — Gateway Skeleton

Read AGENTS.md first and follow strictly.

## Feature
Gateway service — single ingress for all client traffic.

## Sub-Feature / Component
Service entry, chi router, health/readiness/metrics endpoints, graceful shutdown.

## Pre-requisites
- Completed: 02, 05

## Implementation Steps
1. Create `services/gateway/` with layout from AGENTS.md §3.
2. `cmd/main.go`:
   - Load config from env via `pkg/config`.
   - Init `pkg/obs.Logger`, `pkg/obs.Tracer`.
   - Init Redis pool (`pkg/redis` or direct `go-redis`).
   - Build chi router with middleware skeleton (empty, filled in 11).
   - Mount `/healthz`, `/readyz`, `/metrics`.
   - Listen on `:8080`.
   - Trap SIGINT/SIGTERM → `server.Shutdown(ctx)` with 10s timeout.
3. `Dockerfile` multi-stage Alpine.
4. Deploy wiring lives in cloud-init (`edge.sh.tftpl`); filled in prompt 15. No `fly.toml`.
5. `services/gateway/go.mod` + add to `go.work`.

## Files to Create / Modify
- `services/gateway/cmd/main.go`
- `services/gateway/Dockerfile`
- `services/gateway/go.mod`
- `go.work`

## Testing
- **Unit**: handler test for `/healthz` returns 200.
- **Manual**: `go run ./services/gateway` → `curl localhost:8080/healthz` → `{"status":"ok"}`.

## Done When
- [ ] Service binary builds.
- [ ] `/healthz` returns 200.
- [ ] SIGINT triggers shutdown logs.
- [ ] Logs are JSON with service field.
