# 18 — Identity Profile Endpoints

Read AGENTS.md first and follow strictly.

## Feature
Buyer/merchant profile self-service.

## Sub-Feature / Component
`GET /profile/me` and `PUT /profile/me` handlers — read user from header injected by gateway, query/update via service-role Postgres connection.

## Pre-requisites
- Completed: 17

## Implementation Steps
1. `internal/model/profile.go`: `Profile` struct + DTOs (`UpdateProfileRequest`).
2. `internal/repository/profile.go`: `Get(ctx, userID)` and `Update(ctx, userID, fields)` using pgx.
3. `internal/service/profile.go`: thin wrapper, no business rules yet, calls audit emit on Update.
4. `internal/handler/profile.go`:
   - `GET /profile/me`: read `X-User-ID` header, fetch, return as JSON envelope.
   - `PUT /profile/me`: parse body, validate via go-playground/validator, call service.Update.
5. Wire routes in `cmd/main.go`.
6. Audit emit on update: before-state + after-state diff.

## Files to Create / Modify
- `services/identity/internal/{model,repository,service,handler}/profile.go`
- `services/identity/cmd/main.go`
- `services/identity/internal/handler/profile_test.go`

## Testing
- **Unit**: handler tests with mocked repo (4 cases: ok, not found, validation fail, db error).
- **Integration**: real Postgres via dockertest; insert profile; call handler; verify response.
- **Manual**: via gateway, `curl -H "Authorization: Bearer <jwt>" http://localhost:8080/profile/me` returns profile.

## Done When
- [ ] GET returns profile of authenticated user.
- [ ] PUT validates and updates.
- [ ] Audit event emitted on update.
- [ ] OTel span wraps both handlers.
- [ ] Cross-user access blocked by RLS even with service-role (set `request.jwt.claim.sub` explicitly).
