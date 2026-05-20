# 15 — Gateway Fly.io Deploy

Read AGENTS.md first and follow strictly.

## Feature
Production deployment of gateway to Fly.io.

## Sub-Feature / Component
Multi-stage Dockerfile, `fly.toml` config (always-on, autoscale=1, health checks), secret loading script.

## Pre-requisites
- Completed: 14
- `flyctl auth login` complete.
- Cloudflare DNS prepared (prompt 04).

## Implementation Steps
1. `services/gateway/Dockerfile`:
   - Stage 1 (builder): `golang:1.22-alpine`, `CGO_ENABLED=0 go build -trimpath -ldflags='-s -w' -o /out/gateway ./services/gateway/cmd`.
   - Stage 2 (runner): `gcr.io/distroless/static-debian12`, copy binary, `USER nonroot`, `ENTRYPOINT ["/gateway"]`.
2. `services/gateway/fly.toml`:
   - `app = "eshop-gateway"`, primary region close to users (e.g., `bom` for India).
   - `[http_service]` internal_port=8080, force_https=true.
   - `[[http_service.checks]]` path=`/readyz`, interval=10s, timeout=5s.
   - `[vm]` cpu_kind="shared", cpus=1, memory_mb=256.
   - `min_machines_running = 1` (always-on).
   - Concurrency limits: `soft_limit=200`, `hard_limit=250`.
3. `services/gateway/scripts/set-secrets.sh`:
   - Sets all required env via `flyctl secrets set` reading from a sourced file.
4. `flyctl launch --no-deploy` to register app, then `flyctl deploy`.

## Files to Create / Modify
- `services/gateway/Dockerfile`
- `services/gateway/fly.toml`
- `services/gateway/scripts/set-secrets.sh`
- `.dockerignore`

## Testing
- **Manual**:
  - `flyctl deploy` succeeds.
  - `flyctl logs -a eshop-gateway` shows startup line.
  - `curl https://eshop-gateway.fly.dev/healthz` → 200.
  - Point Cloudflare `api.<domain>` to gateway; `curl https://api.<domain>/healthz` works.

## Done When
- [ ] App deployed, health check green in Fly dashboard.
- [ ] Cloudflare proxy routes correctly.
- [ ] Secrets set, not committed.
- [ ] Image size < 30 MB (distroless static).
