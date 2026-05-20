# 35 — Inventory Stock CRUD

Read AGENTS.md first and follow strictly.

## Feature
Merchant stock management.

## Sub-Feature / Component
GET stock level, PUT update (merchant own), GET merchant own list, GET admin low-stock report.

## Pre-requisites
- Completed: 34

## Implementation Steps
1. `repository/stock.go`: pgx `Get(ctx, productID)`, `Upsert(ctx, productID, qty, threshold)`, `ListByMerchant`, `LowStock(ctx, threshold)`.
2. `service/stock.go`: enforces `merchant_id == ctx user`; audit emit on every update.
3. `handler/stock.go`:
   - `GET /inventory/:productId` (internal call, no auth — gateway restricts).
   - `PUT /inventory/:productId` (merchant own).
   - `GET /inventory/merchant`.
   - `GET /admin/inventory/low-stock`.
4. Mutations publish `stock.updated` event.

## Files to Create / Modify
- `services/inventory/internal/{model,repository,service,handler}/stock.go`
- `services/inventory/cmd/main.go`

## Testing
- **Unit**: handlers with mocked service.
- **Integration**: real PG; PUT updates, GET reflects.
- **Manual**: merchant sets stock → reads back; admin sees low-stock list.

## Done When
- [ ] CRUD functional.
- [ ] Negative qty rejected (DB constraint).
- [ ] Audit on update.
- [ ] Low-stock threshold per product.
