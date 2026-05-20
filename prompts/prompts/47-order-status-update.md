# 47 — Merchant Status Update

Read AGENTS.md first and follow strictly.

## Feature
Merchant moves order through lifecycle states (paid → packed → shipped → delivered).

## Sub-Feature / Component
`PUT /orders/:id/status` with state machine enforcement; events per transition.

## Pre-requisites
- Completed: 46

## Implementation Steps
1. `service/status.go`:
   - Allowed transitions:
     - `paid → packed`
     - `packed → shipped` (only via prompt 46 tracking endpoint, not here)
     - `shipped → delivered`
     - `* → cancelled` (admin/merchant before paid) — separate flow.
   - Reject invalid transitions with 422.
   - Publish `order.{newStatus}` event.
   - Audit emit with before+after.
2. `handler/status.go`: body `{status, note?}`.

## Files to Create / Modify
- `services/order/internal/service/status.go`
- `services/order/internal/handler/status.go`

## Testing
- **Unit**: each illegal transition rejected; legal ones publish event.
- **Integration**: full lifecycle via state changes.

## Done When
- [ ] State machine enforced.
- [ ] Event per transition.
- [ ] Audit covers reason note.
- [ ] No admin bypass without explicit admin path.
