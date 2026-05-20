# 27 — Catalog Public Search

Read AGENTS.md first and follow strictly.

## Feature
Public product search backed by Elasticsearch.

## Sub-Feature / Component
`GET /products?q=…&category=…&minPrice=…&maxPrice=…&page=…&size=…&sort=…` querying ES with multi-match + filters + facets.

## Pre-requisites
- Completed: 24

## Implementation Steps
1. `model/search.go`: `SearchRequest`, `SearchResponse` (items, total, facets, page, size).
2. `internal/search/query.go`:
   - Build ES query:
     - `bool.must`: `multi_match` on `title^3, description`.
     - `bool.filter`: term `status=active`, range `price_inr_paise`, terms `categories`.
     - `aggs`: `categories` terms agg, `price_buckets` histogram.
   - Pagination via `from`/`size` (max size 50; cap server-side).
   - Sort: `_score` (default), `price_asc`, `price_desc`, `created_at_desc`.
3. `handler/search.go`: parse query params, validate, call search, map response.
4. Trace each ES query as child span of request.
5. Add `X-Total-Count` header for client pagination.

## Files to Create / Modify
- `services/catalog/internal/model/search.go`
- `services/catalog/internal/search/query.go`
- `services/catalog/internal/handler/search.go`

## Testing
- **Unit**: query builder produces expected ES DSL JSON for sample inputs.
- **Integration**: index 5 products, search returns sorted/filtered results.
- **Manual**:
  - `curl 'localhost:8080/products?q=shoe&minPrice=1000&maxPrice=5000&sort=price_asc'` → ordered results.
  - `curl 'localhost:8080/products?q=shoe&size=200'` → capped to 50.
  - Trace in Jaeger shows ES span.

## Done When
- [ ] Full-text + filter + facet works.
- [ ] Pagination capped.
- [ ] Sort options functional.
- [ ] ES trace visible.
- [ ] Empty query returns recent products by default.
