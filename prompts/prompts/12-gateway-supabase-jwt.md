# 12 — Gateway Supabase JWT Verification

Read AGENTS.md first and follow strictly.

## Feature
Authenticated route protection — only requests carrying a valid Supabase JWT reach backend services.

## Sub-Feature / Component
JWT verify middleware using Supabase JWKS endpoint, claims extracted into `context.Context`, RBAC enforcement helper.

## Pre-requisites
- Completed: 11
- Supabase project provisioned; `SUPABASE_URL`, `SUPABASE_JWKS_URL`, `SUPABASE_JWT_AUD` env set.

## Implementation Steps
1. `pkg/auth/jwt.go`:
   - `JWKSCache` struct: fetches JWKS from Supabase, caches with `keyfunc.Keyfunc` (or manual cache + refresh every 1 hr).
   - `Verify(ctx, tokenStr) (Claims, error)` returns custom `Claims` struct with `UserID`, `Email`, `Role`, `Aud`, `Exp`.
   - Custom claims read from `user_metadata.role` and `app_metadata.role` (admin set via `app_metadata`).
2. `services/gateway/internal/middleware/auth.go`:
   - `RequireAuth` middleware: reads `Authorization: Bearer <token>`, verifies, injects claims into ctx via `auth.ContextWithClaims`.
   - `RequireRole(...roles)` middleware: returns 403 unless claims.Role in allowlist.
   - `OptionalAuth` middleware: parses if present, never blocks.
3. Routes that need auth wrapped: all `/profile/*`, `/orders/*`, `/cart/*`, `/returns/*`. Admin routes wrapped with `RequireRole("admin")`.
4. Public routes: `/products/*` GET, `/categories/*` GET, `/auth/*` (handled by Supabase directly).

## Files to Create / Modify
- `pkg/auth/jwt.go`
- `pkg/auth/context.go`
- `pkg/auth/claims.go`
- `services/gateway/internal/middleware/auth.go`
- `services/gateway/cmd/main.go` (apply middleware to routes)

## Testing
- **Unit**:
  - Valid token → claims extracted.
  - Expired token → 401.
  - Wrong audience → 401.
  - Tampered signature → 401.
  - Missing token on protected route → 401.
  - Wrong role → 403.
- **Integration**: real Supabase test token (created via SDK) → request passes.

## Done When
- [ ] All token edge cases return correct status.
- [ ] JWKS cached, refreshed without service restart.
- [ ] Claims accessible via `auth.ClaimsFrom(ctx)`.
- [ ] Service-role key never used in JWT verify.
