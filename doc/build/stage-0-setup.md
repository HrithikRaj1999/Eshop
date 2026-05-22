# Stage 0 — Setup & Local Infra

**Goal:** tools, accounts, and a one-command local backing stack. Nobody writes
feature code until `make dev` boots clean.

**Roles:** DevOps leads. Backend + Frontend install toolchains in parallel.

## 0.1 Toolchain (everyone)

| Tool | Ver | Check |
|---|---|---|
| Go | 1.22+ | `go version` |
| Node + pnpm | 20+ | `node -v && pnpm -v` |
| Docker + Compose v2 | — | `docker compose version` |
| golangci-lint | — | `golangci-lint --version` |
| golang-migrate | — | `migrate -version` |

Terraform + hcloud CLI: only needed at Stage 9.

## 0.2 Accounts (DevOps + lead)

- **Supabase** project → DB connection string (Supavisor 6543), anon key, JWKS URL.
- **Cloudflare** → R2 bucket `eshop-products` (used Stage 5+).
- **Razorpay** test keys (Stage 6). **Resend** key (Stage 7; Mailhog covers dev).
- **Grafana Cloud** (Stage 8). **Hetzner** token (Stage 9).

Fill what you have now into `.env.local` (`cp .env.example .env.local`). Never commit it.

## 0.3 Local infra (DevOps) — prompt [03](../../prompts/prompts/03-docker-compose-dev.md)

Build `infra/docker-compose.yml`: postgres, redis, rabbitmq(+mgmt), elasticsearch, kibana, mailhog. Healthchecks + volumes.

> For the walking skeleton you only strictly need **postgres**. Bring the rest up
> too — they're free locally and later stages need them.

## Local verify
```bash
make dev
docker compose -f infra/docker-compose.yml ps    # healthy
psql postgres://postgres@localhost:5432/postgres -c '\l'
open http://localhost:15672   # rabbitmq  ·  :8025 mailhog  ·  :9200 ES
```

## Exit gate
- [ ] Toolchain installed (everyone).
- [ ] Supabase project live; connection string captured.
- [ ] `.env.local` created.
- [ ] `make dev` → containers healthy; Postgres reachable.
- [ ] Commit: `feat(infra): local docker-compose dev stack`.
