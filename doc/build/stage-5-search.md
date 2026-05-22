# Stage 5 — Depth Pass: Search + Images + Cache

**Goal:** upgrade catalog from plain SQL list to real fuzzy search, image upload,
and caching. Applied to the working catalog from Stage 1.

**Roles:** Backend (ES + R2 + Redis). Frontend (search/filter UI).

---

## 5.1 Elasticsearch dual-write — prompts [24](../../prompts/prompts/24-catalog-elastic-sync.md), [29](../../prompts/prompts/29-self-host-elasticsearch.md)
- On product create/update: write Postgres **and** ES index `products-v1` (dual-write + retry queue on ES failure).
- Backfill command to index existing rows.
- ES runs on local compose (dev) / the `search` box (prod).

## 5.2 Public search — prompt [27](../../prompts/prompts/27-catalog-public-search.md)
- `GET /products?q=&filters=&facets=` → ES query (fuzzy, facets), not SQL.
- Frontend: search bar + facet filters.

## 5.3 Images to R2 — prompt [25](../../prompts/prompts/25-catalog-r2-upload.md)
- Presigned PUT to Cloudflare R2; store CDN URL on product.

## 5.4 Redis cache-aside — prompt [26](../../prompts/prompts/26-catalog-redis-cache.md)
- `prod:{id}` 5min TTL on detail; categories 1hr.

## Local verify
```bash
# create product → appears in ES (Kibana: GET products-v1/_search)
# search "te" → fuzzy-matches "Tee"
# upload image → R2 URL renders on detail
# kill ES → create still 200, write retry-queues
```

## Exit gate
- [ ] Search served by ES with facets; create dual-writes PG+ES.
- [ ] ES down → no client 500 (retry queue).
- [ ] Image upload to R2 works; cache-aside on detail.
- [ ] Lint + tests green.
