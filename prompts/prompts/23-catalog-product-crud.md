# 23 — Catalog Product CRUD

Read AGENTS.md first and follow strictly.

## Feature
Merchant product create / read / update / delete.

## Sub-Feature / Component
Handlers + service + repository for product lifecycle, audit emit per mutation, outbox event per mutation.

## Pre-requisites
- Completed: 22

## Implementation Steps
1. `model/product.go`: `Product` struct + `CreateProductRequest`, `UpdateProductRequest` DTOs with validation tags.
2. `repository/product.go`: pgx queries — `Create`, `GetByID`, `Update`, `SoftDelete` (sets status='removed'), `ListByMerchant`.
3. `service/product.go`:
   - `Create`: insert + audit emit + outbox publish `product.created` + (later) ES sync — all in same transaction via outbox.
   - `Update`: read before-state, update, emit audit with diff, publish `product.updated`.
   - `Delete`: soft-delete, audit, publish `product.deleted`.
4. `handler/product.go`:
   - `POST /products` (merchant) — reads `X-User-ID` for merchant_id.
   - `GET /products/:id` (public) — uses Redis cache (later prompt).
   - `PUT /products/:id` (merchant own) — verifies `product.merchant_id == ctx user`.
   - `DELETE /products/:id` (merchant own).
   - `GET /products/merchant` — merchant own listings.
5. Wire routes.

## Files to Create / Modify
- `services/catalog/internal/{model,repository,service,handler}/product.go`
- `services/catalog/cmd/main.go`

## Testing
- **Unit**: each handler with mocked service (success, validation fail, not own, not found, db error).
- **Integration**: full CRUD against dockertest PG; verify outbox row written per mutation.
- **Manual**: as merchant, `curl -X POST .../products` creates; another merchant cannot update.

## Done When
- [ ] CRUD handlers functional.
- [ ] Cross-merchant edit blocked (defence-in-depth — RLS + service check).
- [ ] Audit event emitted on every mutation.
- [ ] Outbox row written in same transaction.
- [ ] Validation rejects negative prices, missing titles.
