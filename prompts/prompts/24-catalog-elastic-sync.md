# 24 — Catalog Elasticsearch Sync

Read AGENTS.md first and follow strictly.

## Feature
Products indexed in Elasticsearch for search.

## Sub-Feature / Component
ES index mapping; dual-write pattern (Postgres + ES) with retry queue on ES failure; backfill command.

## Pre-requisites
- Completed: 23, 29 (self-hosted ES on the `search` box)
- Elasticsearch reachable at `ELASTICSEARCH_URL` (`http://10.0.1.19:9200` on the fleet, or local ES from docker-compose).

## Implementation Steps
1. `internal/search/mapping.go`:
   - Connect to ES at `config.ELASTICSEARCH_URL` (configured via `ELASTICSEARCH_URL` env, default `http://eshop-es.internal:9200`).
   - Index name `products-v1`, alias `products`.
   - Mapping: `title` (text, English analyzer), `description` (text), `price_inr_paise` (long), `merchant_id` (keyword), `categories` (keyword array), `status` (keyword), `attributes` (flattened), `created_at` (date).
   - On boot, create index + alias idempotently.
2. `internal/search/sync.go`:
   - `Index(ctx, product)` — PUT `/products/_doc/{id}`.
   - `Delete(ctx, id)` — DELETE.
   - On failure, push to retry queue (Redis list `catalog:es:retry`) — separate worker drains every 30s.
3. Hook into product service: after Postgres commit + outbox row, call `Index`. ES failure does not fail the request (eventual consistency).
4. CLI `cmd/backfill/main.go`: scans all products and reindexes (for index migrations / rebuilds).
5. Test: drop index, run backfill, verify search returns all.

## Files to Create / Modify
- `services/catalog/internal/search/mapping.go`
- `services/catalog/internal/search/sync.go`
- `services/catalog/internal/worker/es_retry.go`
- `services/catalog/cmd/backfill/main.go`

## Testing
- **Unit**: sync handles 4xx vs 5xx (4xx no retry, 5xx retry).
- **Integration**: create product → present in ES via `GET /products/_search` against self-hosted ES; kill ES → retry queue accumulates; bring ES back → drains.
- **Manual**: Kibana (self-hosted) → Discover → `products-v1` shows test records.

## Done When
- [ ] Index + alias created.
- [ ] ES client connects via `ELASTICSEARCH_URL` (self-hosted, not Elastic Cloud).
- [ ] Create/update/delete reflected in ES within 5s.
- [ ] Retry queue handles ES outage gracefully.
- [ ] Backfill command works.
- [ ] Kibana shows indexed documents.
