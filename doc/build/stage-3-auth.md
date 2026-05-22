# Stage 3 — Depth Pass: Auth + Gateway + RLS

**Goal:** secure the working app. Add login, roles, the API gateway (single
ingress), and Row-Level Security. This is the first **production pattern** layer —
applied to features that already work.

**Roles:** Backend (gateway, JWT, RLS, identity service). Frontend (auth pages,
attach token). DevOps (gateway in compose).

---

## 3.1 Identity service + profiles — prompts [16](../../prompts/prompts/16-identity-skeleton.md)–[20](../../prompts/prompts/20-identity-events.md)
- New `identity` service; `profiles` table (FK to Supabase `auth.users`).
- Roles: buyer / merchant / admin.

## 3.2 Gateway appears — prompts [10](../../prompts/prompts/10-gateway-skeleton.md)–[14](../../prompts/prompts/14-gateway-routing.md)
- New `gateway` service = single ingress on `:8000`.
- Middleware: RequestID → Logger → Recover → CORS → **JWT verify (Supabase JWKS)** → RBAC → route to services.
- **Frontend now calls only the gateway** (`VITE_API_URL=http://localhost:8000`), not each service. Services move behind it.
- Per-user Redis rate-limit (prompt [13](../../prompts/prompts/13-gateway-rate-limit.md)).

## 3.3 RLS on existing tables — prompts [17](../../prompts/prompts/17-identity-profile-schema.md), [22](../../prompts/prompts/22-catalog-schema-rls.md)
- Go back to the tables built in Stages 1–2; add RLS + policies + tests (AGENTS.md §7):
  - products: merchant edits own (`auth.uid() = merchant_id`); public read.
  - orders/cart: owner-only.
- Replace the "fixed dev user id" hacks with the real `auth.uid()` from the JWT.

## 3.4 Frontend auth — prompt [83](../../prompts/prompts/83-supabase-auth-pages.md)
- Supabase Auth pages (sign-in/up/verify/reset).
- Attach JWT to gateway requests; role-gate merchant/admin routes.

## Local verify
```bash
go run ./services/gateway & ...identity & ...catalog & cart & order &
# sign up via Supabase → get JWT
curl localhost:8000/products -H "Authorization: Bearer $JWT"   # via gateway
# bad token → 401 ; buyer hitting /admin/* → 403
# RLS: buyer sees only own orders
```

## Exit gate
- [ ] All frontend traffic flows through the gateway with a JWT.
- [ ] JWT verify (401 on bad), RBAC (403 on wrong role), per-user rate-limit (429).
- [ ] RLS enforced + tested on products/orders/cart/profiles.
- [ ] Dev-user hacks removed; real `auth.uid()` everywhere.
- [ ] Lint + tests green.

## Senior-dev note
Introducing the gateway here (not Stage 1) is deliberate: juniors first learn a
plain service, *then* learn why a gateway + JWT centralizes auth. Retrofitting it
onto working features makes the value obvious.
