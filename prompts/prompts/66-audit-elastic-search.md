# 66 — Audit Full-Text Search via ES

Read AGENTS.md first and follow strictly.

## Feature
Full-text + faceted search across audit log via Elasticsearch.

## Sub-Feature / Component
`POST /admin/audit/search` accepting ES-style query DSL (whitelisted subset).

## Pre-requisites
- Completed: 63, 64

## Implementation Steps
1. `search/query.go`:
   - Accept body `{q, filters{...}, facets[...], from, size, sort}`.
   - Build ES query: `multi_match` on `action, service, entity_type, actor_role`, `term` filters on enums, `range` on `occurred_at`, `nested` on `diff`.
   - Aggregations: count by action, by service, by actor_id.
2. `handler/search.go`: validate, execute, shape response.

## Files to Create / Modify
- `services/audit/internal/search/query.go`
- `services/audit/internal/handler/search.go`

## Testing
- **Integration**: query for `action: blocked` returns user.blocked events.
- **Manual**: admin runs search, sees results + facets.

## Done When
- [ ] Search returns expected events.
- [ ] Facets aggregated correctly.
- [ ] Pagination capped.
- [ ] No arbitrary ES DSL accepted (whitelist only).
