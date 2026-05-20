# 83 — Supabase Auth Pages

Read AGENTS.md first and follow strictly.

## Feature
Sign-in, sign-up, forgot-password, email verification screens.

## Sub-Feature / Component
4 routes using Supabase Auth client SDK directly from frontend; protected route helper; auth store via Zustand.

## Pre-requisites
- Completed: 82

## Implementation Steps
1. `lib/supabase.ts`: client init with anon key only.
2. `stores/auth.ts` (Zustand): `session`, `user`, `setSession`, `signOut`, `loading`. Hydrate from `supabase.auth.getSession()` on mount and subscribe to `onAuthStateChange`.
3. Routes:
   - `/sign-in` — email + password OR Google OAuth via `supabase.auth.signInWithOAuth`.
   - `/sign-up` — name, email, password, role selector (buyer/merchant).
   - `/forgot-password` — sends reset email via `supabase.auth.resetPasswordForEmail`.
   - `/verify-email` — link target after Supabase sends verify mail.
4. RHF + Zod schemas with inline error display.
5. `RequireAuth` route guard + `RequireRole(...)` redirect to `/sign-in?next=...`.
6. After successful auth: redirect to `/` (buyer) or `/merchant` or `/admin` based on `app_metadata.role`.

## Files to Create / Modify
- `frontend/src/lib/supabase.ts`
- `frontend/src/stores/auth.ts`
- `frontend/src/pages/auth/{SignIn,SignUp,ForgotPassword,VerifyEmail}.tsx`
- `frontend/src/components/RequireAuth.tsx`
- `frontend/src/router.tsx` (mount routes)

## Visual Reference
@prompt_material/83-auth.png (TBD — produce Figma)

## Testing
- **Unit**: form validation rejects invalid email; redirect after sign-in correct.
- **Manual**: sign up new user → email arrives (Mailhog or Resend dev) → verify → land on `/`.

## Done When
- [ ] Email/password auth works.
- [ ] OAuth (Google) configured.
- [ ] Reset email sent.
- [ ] Auth state survives page refresh.
- [ ] Protected routes redirect when not signed in.
- [ ] No service-role key on client.
