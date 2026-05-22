# 15 — Gateway Deploy (Hetzner box + Cloudflare Tunnel)

Read AGENTS.md first and follow strictly.

## Feature
Deploy the gateway to its Hetzner box (`gateway`, private IP `10.0.1.10`) and expose it through a Cloudflare Tunnel — no public port.

## Sub-Feature / Component
Multi-stage distroless Dockerfile, image pushed to GHCR, run on the gateway box by cloud-init alongside the `cloudflared` container. Secrets delivered out-of-band.

## Pre-requisites
- Completed: 14, 04 (fleet + Tunnel created).
- `infra/terraform` fleet provisioned (`make up`).
- Cloudflare named Tunnel exists; its token available.

## Implementation Steps
1. `services/gateway/Dockerfile`:
   - Stage 1 (builder): `golang:1.22-alpine`, `CGO_ENABLED=0 go build -trimpath -ldflags='-s -w' -o /out/gateway ./services/gateway/cmd`.
   - Stage 2 (runner): `gcr.io/distroless/static-debian12`, copy binary, `USER nonroot`, `ENTRYPOINT ["/gateway"]`.
2. Build + push to GHCR: `docker build -t ghcr.io/<org>/eshop/gateway:latest -f services/gateway/Dockerfile . && docker push ...`. (CI does this on `main` — prompt 06.)
3. The gateway box's cloud-init (`infra/terraform/cloud-init/edge.sh.tftpl`) already:
   - runs `ghcr.io/<org>/eshop/gateway:latest` with `--network host` on port 8000,
   - runs `cloudflare/cloudflared` as a second container reading `CLOUDFLARE_TUNNEL_TOKEN`.
4. Deliver secrets to the box, then restart:
   ```bash
   scp .env.prod root@<gateway-ip>:/opt/eshop/.env
   ssh root@<gateway-ip> 'docker restart gateway cloudflared'
   ```
   `.env` must include `CLOUDFLARE_TUNNEL_TOKEN`, Supabase JWKS URL, Redis/RabbitMQ private addrs.
5. In Cloudflare Zero Trust, route the Tunnel hostname `api.<domain>` → `http://127.0.0.1:8000`.

## Files to Create / Modify
- `services/gateway/Dockerfile`
- `.dockerignore`
- (deploy wiring lives in `infra/terraform/cloud-init/edge.sh.tftpl` — no per-service `fly.toml`)

## Testing
- **Manual**:
  - Image pulls + container `Up` on the box (`ssh root@<gateway-ip> docker ps`).
  - `ssh root@<gateway-ip> 'curl -s localhost:8000/healthz'` → 200.
  - Tunnel `Healthy`; `curl https://api.<domain>/healthz` → 200 from the public internet.

## Done When
- [ ] Gateway container running on the gateway box, `/healthz` green locally.
- [ ] Cloudflare Tunnel routes `api.<domain>` → gateway with no open inbound port.
- [ ] Secrets in `/opt/eshop/.env`, not committed.
- [ ] Image size < 30 MB (distroless static).
- [ ] No `fly.toml` / `flyctl` anywhere.
