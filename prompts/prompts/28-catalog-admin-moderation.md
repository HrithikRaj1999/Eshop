# 28 — Catalog Admin Moderation

Read AGENTS.md first and follow strictly.

## Feature
Admin oversight of all products — list, force-delete fraudulent listings, manage categories.

## Sub-Feature / Component
`GET /admin/products` (paginated, includes hidden + removed), `DELETE /admin/products/:id` (force soft-delete regardless of merchant), `POST /categories`, `DELETE /categories/:id`.

## Pre-requisites
- Completed: 27

## Implementation Steps
1. `repository/admin.go`:
   - `ListAll(ctx, filters)` — bypasses status filter, includes merchant join.
   - `ForceDelete(ctx, id, adminID, reason)` — sets status='removed', logs reason in audit.
2. `service/admin.go`:
   - On force-delete: audit with `actor_role=admin`, `reason`; publish `product.removed` event; invalidate cache; remove from ES.
3. `service/category.go`:
   - Create/Delete with admin RBAC enforcement.
4. `handler/admin.go`: `GET /admin/products`, `DELETE /admin/products/:id`, `POST /categories`, `DELETE /categories/:id`.
5. Routes wrapped with admin role check at gateway (already done in prompt 12).

## Files to Create / Modify
- `services/catalog/internal/{repository,service,handler}/admin.go`
- `services/catalog/internal/{repository,service,handler}/category.go`
- `services/catalog/cmd/main.go`

## Testing
- **Unit**: admin endpoints with mocked repo (success + RBAC failure paths).
- **Integration**: admin deletes any merchant's product; non-admin gets 403.
- **Manual**: admin token → `DELETE /admin/products/<id>` succeeds; merchant token same call → 403.

## Done When
- [ ] All admin endpoints functional.
- [ ] Audit event includes reason on force-delete.
- [ ] Cache + ES synced on force-delete.
- [ ] RBAC enforced (no leakage to merchant role).
