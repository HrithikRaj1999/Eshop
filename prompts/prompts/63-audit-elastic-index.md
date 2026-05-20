# 63 — Audit Elasticsearch Index

Read AGENTS.md first and follow strictly.

## Feature
Audit events indexed in Elasticsearch for full-text search via Kibana and admin UI.

## Sub-Feature / Component
ES index `audit-v1`, alias `audit`; dual-write from consumer with retry queue; retention policy.

## Pre-requisites
- Completed: 62

## Implementation Steps
1. `internal/search/audit_mapping.go`:
   - Index mapping: all event fields with appropriate analyzers (`action` keyword, `entity_id` keyword, `before_state` flattened, `after_state` flattened, `diff` flattened, `occurred_at` date).
2. Consumer extension: after Postgres insert succeeds, push to ES; on ES failure, queue in Redis list `audit:es:retry`.
3. `worker/es_retry.go` drains every 30s.
4. ILM policy: rotate indices monthly (`audit-YYYY-MM`); delete after 365 days.

## Files to Create / Modify
- `services/audit/internal/search/audit_mapping.go`
- `services/audit/internal/consumer/handler.go` (extend)
- `services/audit/internal/worker/es_retry.go`

## Testing
- **Integration**: emit event → present in both PG and ES.
- **Manual**: Kibana Discover on `audit` shows events with all fields searchable.

## Done When
- [ ] Index + alias created.
- [ ] Dual-write atomic from consumer's perspective (PG succeeds first, ES retried separately).
- [ ] Kibana shows events.
- [ ] Monthly rotation works.
