# Stage 9 — Dockerize → Harden → Deploy (last)

**Goal:** package the working system into images, prove it under load/chaos, then
run it on the Hetzner fleet. Only now does the cloud appear.

**Roles:** DevOps leads. Backend supports Dockerfiles/chaos. Frontend ships Pages.

---

## 9.1 Dockerize — per-service Dockerfiles
- Multi-stage distroless (`golang:1.22-alpine` build → `distroless/static-debian12`, `USER nonroot`, < 30 MB).
- Extend `infra/docker-compose.yml` (or `compose.app.yml`) to run all 9 services + infra.
- `docker compose up` runs the **whole system** locally — the dress rehearsal for the fleet.

## 9.2 Harden — prompts [100](../../prompts/prompts/100-k6-load-test.md)–[103](../../prompts/prompts/103-security-review.md)
- k6: 100 RPS / 5 min through the gateway.
- Chaos: `docker stop rabbitmq` mid-checkout → outbox replays, zero lost events.
- DDoS sim: burst → rate-limit 429s.
- Security review (agent): secrets, RLS, injection, XSS, PII, HMAC.

## 9.3 CI — prompt [06](../../prompts/prompts/06-github-actions-ci.md)
- `ci.yml`: lint + test on PR. `deploy.yml`: build + push images to GHCR on `main`, refresh boxes.

## 9.4 Deploy fleet — prompts [04](../../prompts/prompts/04-terraform-fleet.md), [15](../../prompts/prompts/15-gateway-deploy.md), [99](../../prompts/prompts/99-cloudflare-pages-deploy.md)
- `infra/terraform/`: `TF_VAR_hcloud_token`, fill `terraform.tfvars`, `make init` → `plan` → `up`.
- Cloudflare Tunnel on gateway box; deliver `CLOUDFLARE_TUNNEL_TOKEN` + secrets to `/opt/eshop/.env` per box.
- Frontend → Cloudflare Pages.
- `curl https://api.<domain>/healthz` 200 via Tunnel.
- **`make down`** when done — fleet bills hourly. See [`../architechture.md`](../architechture.md) §9.

## What deploy adds vs local (only this)
*Where* containers run (10 boxes), *how* they network (private `10.0.1.x`),
*ingress* (Tunnel). Everything else is identical to 9.1 — that's why deploy is easy now.

## Exit gate
- [ ] All 9 images < 30 MB; `docker compose up` runs the whole system.
- [ ] k6 + chaos + security review pass.
- [ ] `make up` → live via Tunnel; full E2E against the fleet.
- [ ] Frontend on Pages.
- [ ] `make down` → zero servers in Hetzner console.

## Not HA — by design
One instance per service. Box death drops that service until `make up`. HA =
future Kubernetes track, out of scope.
