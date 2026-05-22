# 04 — Terraform Hetzner Fleet + Cloudflare Managed Config

Read AGENTS.md first and follow strictly.

## Feature
Infrastructure-as-Code for the deployment. Two concerns:
1. **Compute fleet** — 10 ephemeral Hetzner VPS (one per service) provisioned by Terraform.
2. **Cloudflare managed config** — DNS, R2 bucket, WAF, per-IP rate-limit, and the Tunnel that fronts the gateway.

Supabase, Redis, RabbitMQ, and Elasticsearch are NOT managed cloud services here — Redis/RabbitMQ/ES run as containers on fleet boxes (`msgcache`, `search`), and Supabase is created via its dashboard.

## Sub-Feature / Component
- Terraform module in `infra/terraform/` (already scaffolded): `versions.tf`, `variables.tf` (the `services` map), `network.tf` (private net + firewall + SSH key), `servers.tf` (`for_each` fleet), `cloud-init/*.sh.tftpl`, `outputs.tf`, `Makefile`.
- Cloudflare: DNS records, R2 bucket `eshop-products`, WAF managed ruleset, Rate-Limit rule on `/api/*` (1000/min/IP), and a **named Tunnel** whose token is delivered to the gateway box out-of-band as `CLOUDFLARE_TUNNEL_TOKEN`.

## Pre-requisites
- Completed: 01
- Accounts: Hetzner Cloud (API token), Cloudflare (domain + API token), Supabase, Resend, Grafana Cloud.
- `export TF_VAR_hcloud_token=...` in your shell. NEVER commit it.
- `terraform.tfvars` filled from `terraform.tfvars.example` (ssh key, admin IP, region, image prefix).

## Implementation Steps
1. `cd infra/terraform && make init` (downloads the `hetznercloud/hcloud` provider).
2. Review the `services` map in `variables.tf` — 10 boxes, static private IPs `10.0.1.10–.19`. Edit box sizes only if needed.
3. `make plan` → confirm 10 servers + network + subnet + firewall + ssh key, no errors.
4. **Cloudflare** (dashboard or a separate small Terraform `cloudflare` provider block — keep it out of the hcloud state if you prefer):
   - DNS: `api.<domain>` → routed by the Tunnel (no A record needed; the Tunnel binds the hostname); `<domain>` + `www` → Pages.
   - R2 bucket `eshop-products`.
   - WAF managed ruleset enabled.
   - **Rate-Limit rule on `/api/*`**: 1000 req/min/IP, action block, bypass `/healthz` `/readyz` `/metrics` (prompt 13).
   - Create a **named Tunnel**; copy its token into the gateway box's `/opt/eshop/.env` as `CLOUDFLARE_TUNNEL_TOKEN` after `make up`.
5. `make up` to provision the fleet. `make ssh` prints SSH commands (non-gateway boxes via the gateway as jump host).
6. **Always `make down` when done** — Hetzner bills hourly while a box exists.

## Files to Create / Modify
- `infra/terraform/*.tf` (scaffolded — extend if adding Cloudflare resources here)
- `infra/terraform/terraform.tfvars` (gitignored)
- Cloudflare Tunnel + R2 + WAF (dashboard or `cloudflare` provider)

## Testing
- **Manual**:
  - `terraform validate` clean; `make plan` shows the expected fleet.
  - `make up` → 10 servers `running` in Hetzner console.
  - `ssh -J root@<gateway-ip> root@10.0.1.18` reaches the msgcache box; RabbitMQ Mgmt UI on `:15672` over the SSH tunnel.
  - `dig api.<domain>` resolves to Cloudflare; tunnel `Healthy` in the Zero Trust dashboard.
  - `make down` → 0 servers, billing stopped.

## Done When
- [ ] `make plan` runs clean; `make up` provisions all 10 boxes.
- [ ] Private networking verified (box-to-box over `10.0.1.x`).
- [ ] Cloudflare WAF + rate-limit rule + Tunnel confirmed.
- [ ] `TF_VAR_hcloud_token` via env, `CLOUDFLARE_TUNNEL_TOKEN` out-of-band — no secrets in code/tfvars/cloud-init.
- [ ] `make down` destroys cleanly; Hetzner console shows zero servers.
- [ ] No Pulumi, Fly.io, Upstash, CloudAMQP, or Elastic Cloud references remain.
