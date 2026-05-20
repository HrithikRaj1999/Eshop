# 65 — Audit Entity History

Read AGENTS.md first and follow strictly.

## Feature
Full audit timeline for a single entity (product, order, return, etc.).

## Sub-Feature / Component
`GET /admin/audit/entity/:type/:id` returns chronological events for that entity.

## Pre-requisites
- Completed: 64

## Implementation Steps
1. `repository/history.go`:
   - `History(ctx, entityType, entityID, limit) → []Event`.
   - Query uses index `(entity_type, entity_id)`.
2. `handler/history.go`: returns events sorted ascending (oldest first) for timeline rendering.

## Files to Create / Modify
- `services/audit/internal/{repository,handler}/history.go`

## Testing
- **Unit**: returns events for entity only; respects limit.
- **Integration**: 5 events on one order across services → all 5 in history.
- **Manual**: admin opens entity history page (later in frontend), sees timeline.

## Done When
- [ ] Returns all events for entity.
- [ ] Sorted chronologically.
- [ ] Limit + pagination supported.
- [ ] Fast (< 100ms on hot index).
