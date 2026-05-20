# 19 — Identity Admin Endpoints

Read AGENTS.md first and follow strictly.

## Feature
Admin controls for user moderation.

## Sub-Feature / Component
`GET /admin/users` (paginated list with filters), `PUT /admin/users/:id/block`, `DELETE /admin/users/:id` (soft delete).

## Pre-requisites
- Completed: 18
- Gateway enforces `RequireRole("admin")` on `/admin/*`.

## Implementation Steps
1. Extend `internal/repository/profile.go`:
   - `List(ctx, filters)` with pagination + filters (role, blocked, search by email/name).
   - `Block(ctx, id, reason)` sets `is_blocked=true`, stores reason in audit.
   - `SoftDelete(ctx, id)` sets `deleted_at`, prevents future logins via Supabase Auth admin API.
2. Add `internal/service/admin.go` calling Supabase Auth admin API (via service-role key) to disable user.
3. Add handlers `internal/handler/admin.go`.
4. Each mutation emits audit event with admin's `actor_id` from `X-User-ID` header.
5. Publish `user.blocked` / `user.deleted` events via outbox.

## Files to Create / Modify
- `services/identity/internal/{repository,service,handler}/admin.go`
- `services/identity/cmd/main.go` (mount routes)

## Testing
- **Unit**: each handler with mocked repo.
- **Integration**: admin blocks user → user.is_blocked=true, audit event present, Supabase Auth call mocked.
- **Manual**: as admin token, `curl -X PUT .../admin/users/<id>/block` → 200; subsequent login as that user fails.

## Done When
- [ ] List paginated and filtered.
- [ ] Block disables Supabase Auth.
- [ ] Soft delete preserves audit trail (row not hard-deleted).
- [ ] Audit events emitted with `actor_id = admin_user_id`.
- [ ] `user.blocked` event in RabbitMQ Mgmt UI.
