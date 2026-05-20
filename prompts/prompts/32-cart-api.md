# 32 — Cart HTTP API

Read AGENTS.md first and follow strictly.

## Feature
Buyer-facing cart endpoints.

## Sub-Feature / Component
5 endpoints: GET cart, POST item, PUT item, DELETE item, DELETE cart. JWT-scoped userId from gateway header.

## Pre-requisites
- Completed: 31

## Implementation Steps
1. `model/cart.go`: `Cart` (items + subtotal placeholder), `AddItemRequest`, `UpdateItemRequest`.
2. `service/cart.go`: validates productId exists by calling Catalog `GET /products/:id` (via internal HTTP client; circuit breaker via `gobreaker`).
3. `handler/cart.go`:
   - `GET /cart` — returns items (no subtotal yet; computed during checkout).
   - `POST /cart/items` — body `{productId, qty}`.
   - `PUT /cart/items/:productId` — body `{qty}`.
   - `DELETE /cart/items/:productId`.
   - `DELETE /cart`.
4. Audit emit on every mutation (cart is per-user, so audit is sparse — but still record changes for support/dispute).

## Files to Create / Modify
- `services/cart/internal/{model,service,handler}/cart.go`
- `services/cart/internal/client/catalog.go` (HTTP client to catalog)
- `services/cart/cmd/main.go`

## Testing
- **Unit**: each handler with mocked service.
- **Integration**: round-trip via gateway, full flow.
- **Manual**:
  - `POST /cart/items {productId,qty:2}` → 200; `GET /cart` shows item.
  - `PUT /cart/items/<id> {qty:5}` → 200.
  - `DELETE /cart/items/<id>` → 204.

## Done When
- [ ] All 5 endpoints functional.
- [ ] productId validated against catalog.
- [ ] Catalog 5xx → 503 with circuit breaker, not 500.
- [ ] Cart isolated per user — user A cannot see user B's cart.
