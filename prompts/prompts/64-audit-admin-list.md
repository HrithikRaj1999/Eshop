# 64 — Audit Admin List Endpoint

Read AGENTS.md first and follow strictly.

## Feature
Admin paginated audit feed with filters.

## Sub-Feature / Component
`GET /admin/audit` with filters: actor_id, service, entity_type, action, date range; pagination.

## Pre-requisites
- Completed: 62

## Implementation Steps
1. `model/query.go`: `ListQuery` struct (page, size ≤ 100, filters).
2. `repository/list.go`:
   - Dynamic query building (avoid SQL injection — use parameterised pgx).
   - Default ordering `occurred_at DESC`.
   - Indexed columns make filters fast.
3. `handler/admin.go`: parse query params, validate, call repo.
4. Response envelope with `total`, `page`, `size`, `items`.

## Files to Create / Modify
- `services/audit/internal/{model,repository,handler}/list.go`

## Testing
- **Unit**: filter combinations produce expected SQL.
- **Integration**: insert 100 events, filter by actor_id → returns expected subset.
- **Manual**: as admin, list events with pagination.

## Done When
- [ ] All filters work.
- [ ] Pagination capped at 100 per page.
- [ ] SQL parameterised.
- [ ] Empty result returns empty array, not 404.
