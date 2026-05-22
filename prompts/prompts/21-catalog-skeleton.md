# 21 — Catalog Service Skeleton

Read AGENTS.md first and follow strictly.

## Feature
Catalog service — products, categories, search.

## Sub-Feature / Component
Service entry, chi router, middleware, health/readiness, Postgres + Redis + Elasticsearch + R2 clients, migrations dir.

## Pre-requisites
- Completed: 05, 16 (identity pattern to mirror)

## Implementation Steps
1. Scaffold `services/catalog/` per standard service layout.
2. `cmd/main.go`:
   - Init observability.
   - Init pgxpool, redis client, ES client (`olivere/elastic/v7` or `elastic/go-elasticsearch/v8`), R2 (S3-compatible, `aws-sdk-go-v2` with custom endpoint).
   - Mount middleware + health endpoints.
   - Boot outbox publisher (reuse `pkg/events`).
3. Deploy: image to GHCR, run on the `catalog` box (`10.0.1.12`) via cloud-init. No `fly.toml`.
4. Add to `go.work`.

## Files to Create / Modify
- `services/catalog/cmd/main.go`
- `services/catalog/Dockerfile`
- `services/catalog/go.mod`
- `services/catalog/internal/{handler,service,repository,model}/.gitkeep`
- `services/catalog/migrations/.gitkeep`

## Testing
- **Unit**: `/healthz` test.
- **Manual**: `go run ./services/catalog` boots; `/readyz` checks PG + Redis + ES + R2.

## Done When
- [ ] Service compiles + boots.
- [ ] All clients initialised.
- [ ] `/readyz` reflects all dependencies.
- [ ] Container runs on the `catalog` box after `make up` (`docker ps` over SSH).
