# 31 — Cart Redis Operations

Read AGENTS.md first and follow strictly.

## Feature
Low-level Redis operations for cart hashes.

## Sub-Feature / Component
Cart data layer: `cart:{userId}` hash storing items as `productId → qty`; TTL 7 days refreshed on each write.

## Pre-requisites
- Completed: 30

## Implementation Steps
1. `internal/repository/cart.go`:
   - `Get(ctx, userID) (map[string]int, error)` → `HGETALL`.
   - `AddOrUpdate(ctx, userID, productID, qty int) error` → `HSET` + `EXPIRE 604800`.
   - `Remove(ctx, userID, productID) error` → `HDEL` + `EXPIRE`.
   - `Clear(ctx, userID) error` → `DEL`.
2. Validate qty: 1 ≤ qty ≤ 99.
3. Wrap each call in OTel span.
4. Idempotency: AddOrUpdate with qty=0 is equivalent to Remove.

## Files to Create / Modify
- `services/cart/internal/repository/cart.go`
- `services/cart/internal/repository/cart_test.go`

## Testing
- **Unit**: each op with miniredis mock.
- **Integration**: real Redis (dockertest) — round-trip add/get/remove/clear.

## Done When
- [ ] All 4 ops implemented.
- [ ] TTL refreshed on every write.
- [ ] qty=0 removes item.
- [ ] Tests cover qty validation.
