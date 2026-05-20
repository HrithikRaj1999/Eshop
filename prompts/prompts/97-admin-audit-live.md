# 97 — Admin Audit Live Timeline

Read AGENTS.md first and follow strictly.

## Feature
**Critical UX feature** — live admin view of "who changed what when" across the platform.

## Sub-Feature / Component
`/admin/audit` with live timeline (Supabase Realtime subscription on `audit.events`), filters, entity drill-down, click row → trace_id → Grafana Tempo deep link.

## Pre-requisites
- Completed: 64, 65, 66

## Implementation Steps
1. `pages/admin/Audit.tsx`:
   - Top: filter bar (service, entity_type, actor, date range, action search).
   - Left: timeline list (paginated server-side).
   - Right: detail panel for selected event — shows `before_state`, `after_state`, `diff` (collapsible JSON tree), `trace_id` (link → Grafana Tempo), `request_id`, IP, UA.
   - Realtime: subscribe to `audit_events` table inserts; prepend new rows with subtle fade-in.
2. Components:
   - `EventRow.tsx` — actor avatar, action chip, entity ref, timestamp relative.
   - `DiffViewer.tsx` — side-by-side before/after JSON.
   - `TimelineFilters.tsx`.
3. Search bar uses `/admin/audit/search` (Elasticsearch).
4. Entity drill-down: clicking entity ref opens history view (`/admin/audit/entity/order/<id>`).

## Files to Create / Modify
- `frontend/src/pages/admin/Audit.tsx`
- `frontend/src/components/audit/{EventRow,DiffViewer,TimelineFilters}.tsx`
- `frontend/src/api/audit.ts`
- `frontend/src/lib/realtime.ts` (Supabase Realtime helper)

## Visual Reference
@prompt_material/97-admin-audit.png (TBD)

## Testing
- **Manual**:
  - Trigger event (block user) in another tab.
  - Audit page shows new row within 1s with fade-in.
  - Click row → diff visible.
  - Click trace_id → Tempo opens with that trace.
  - Click entity → drill-down history.

## Done When
- [ ] Live updates work.
- [ ] Diff renders cleanly.
- [ ] Trace link works.
- [ ] Search via ES works.
- [ ] Filters affect both list + realtime subscription.
- [ ] Performance OK for 100 new events/min.
