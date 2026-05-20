# 26 — Catalog Redis Cache

Read AGENTS.md first and follow strictly.

## Feature
Cache-aside for product detail and category list to reduce DB load.

## Sub-Feature / Component
`product:{id}` and `categories:all` Redis keys with TTL; cache invalidation on update/delete.

## Pre-requisites
- Completed: 23

## Implementation Steps
1. `internal/cache/product.go`:
   - `Get(ctx, id)` → reads Redis `product:{id}` (JSON), returns (product, hit, err). On miss, returns nil hit=false.
   - `Set(ctx, product, ttl)` → SETEX with 5-minute TTL.
   - `Invalidate(ctx, id)` → DEL.
2. `internal/cache/categories.go`:
   - `Get(ctx)` → reads `categories:all`.
   - `Set(ctx, cats, ttl)` → 1-hour TTL.
   - `Invalidate(ctx)` → DEL.
3. Service layer wraps repository:
   - `GetByID`: cache.Get → if miss, repo.GetByID → cache.Set → return.
   - `Update`, `Delete`: repo first, then cache.Invalidate.
4. Add cache hit/miss Prom counter for observability.

## Files to Create / Modify
- `services/catalog/internal/cache/{product,categories}.go`
- `services/catalog/internal/service/product.go` (wrap)
- `services/catalog/internal/service/category.go` (wrap)

## Testing
- **Unit**: cache miss path; cache hit path; invalidation on update.
- **Integration**: GET twice → second is faster, Prom counter shows hit.
- **Manual**: hit `GET /products/:id` repeatedly; observe Redis key TTL via `redis-cli ttl product:<id>`.

## Done When
- [ ] Cache hit/miss metrics emitted.
- [ ] Update/Delete invalidates cache.
- [ ] TTL respected.
- [ ] Stale-while-revalidate NOT used (simple cache-aside).
