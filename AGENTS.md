# AGENTS.md — Eshop Cross-Cutting Rules

**Every prompt in `prompts/prompts/` opens with `Read AGENTS.md first and follow strictly`. This file is that source of truth. Read it once per session, then follow it without exception.**

---

## 1. Project Context

Eshop is a multi-vendor ecommerce platform built as 9 Go microservices on Fly.io + a React 19 SPA on Cloudflare Pages, fronted by Cloudflare's edge (DDoS + WAF + CDN). State lives in Supabase (Postgres + Auth + RLS + Realtime), Upstash Redis (cache + cart + rate-limit), Elastic Cloud (search + audit log search), CloudAMQP RabbitMQ (events), and Cloudflare R2 (images).

Full architecture, cost model, and decisions log: see [`../implementation_plan.md`](../implementation_plan.md). **Do not propose stack changes** — the stack is locked.

---

## 2. Locked Stack (Do Not Substitute)

### Backend (Go 1.22+)
| Concern | Library | Notes |
|---|---|---|
| HTTP router | `go-chi/chi/v5` | NEVER `gorilla/mux`, `gin`, `echo`, `fiber` |
| Postgres driver | `jackc/pgx/v5` | NEVER `database/sql + lib/pq` |
| Redis client | `redis/go-redis/v9` | NEVER `redigo` |
| RabbitMQ client | `rabbitmq/amqp091-go` | Official Go client |
| JWT | `golang-jwt/jwt/v5` | Verify Supabase JWT via JWKS |
| Validation | `go-playground/validator/v10` | Struct tags |
| Logging | `rs/zerolog` | JSON only; NEVER `fmt.Println`, `log.Printf`, `slog` |
| Tracing | `go.opentelemetry.io/otel` + OTLP exporter | W3C trace context |
| Metrics | `prometheus/client_golang` | RED metrics per handler |
| Migrations | `golang-migrate/migrate` | Reversible up + down |
| Testing | `stretchr/testify` + `ory/dockertest` | Table-driven tests |
| Linter | `golangci-lint` | Config in repo root |

### Frontend
| Concern | Tool | Notes |
|---|---|---|
| Framework | React 19 + Vite 5 + TypeScript 5 | Strict mode on |
| Router | React Router v7 | Data router mode |
| Server state | TanStack Query v5 | NEVER fetch in `useEffect` |
| Client state | Zustand | Small slices; no Redux |
| UI primitives | shadcn/ui | Radix-based; install via CLI |
| Styling | Tailwind CSS v4 | Utility classes only; NEVER inline styles or CSS modules |
| Forms | React Hook Form + Zod | Schema-first validation |
| Supabase SDK | `@supabase/supabase-js` | Public anon key only on client |
| Razorpay | `razorpay-checkout.js` | Browser SDK |

### Infrastructure
- Containers: Docker multi-stage Alpine
- Orchestration: Fly.io (`fly.toml` per service)
- IaC: Pulumi (TypeScript) for managed services
- CI/CD: GitHub Actions
- Secrets: `flyctl secrets set` per service; `.env.local` (gitignored) in dev

---

## 3. File Organisation

- **Typical file:** 200–400 lines.
- **Hard cap:** 800 lines. Split larger files.
- **Layout by feature, not by type.** A service's `internal/order/` holds the order handler, service, repository, model together — not separate `handlers/`, `services/`, `repos/` folders.
- **No god files.** A file with 7 unrelated functions is wrong even if it's under 800 lines.

Per-service layout:
```
services/<svc>/
├── cmd/main.go                 # entry, signal handling, graceful shutdown
├── internal/
│   ├── handler/                # HTTP handlers
│   ├── service/                # business logic
│   ├── repository/             # DB + external IO
│   ├── model/                  # DTOs, domain types
│   └── consumer/               # RabbitMQ consumers (if applicable)
├── migrations/                 # NNN_name.up.sql + NNN_name.down.sql
├── Dockerfile                  # multi-stage Alpine
└── fly.toml                    # Fly.io config
```

---

## 4. Go Conventions

- **`context.Context` is always the first parameter.** Never store it in structs. Propagate to every IO call.
- **Error wrapping:** `fmt.Errorf("create order: %w", err)`. Never `errors.New(err.Error())`. Never silent `_ = err`.
- **No `fmt.Println`, `log.Printf`, `slog`.** Use `zerolog` via `pkg/obs.Logger(ctx)`.
- **Struct tags:** `json:"snake_case" validate:"required,email"`.
- **DTOs over `map[string]any`.** API requests/responses are typed structs.
- **Table-driven tests:** `tests := []struct{ name string; ... }{...}; for _, tt := range tests { t.Run(tt.name, func(t *testing.T) { ... }) }`.
- **Mock at the interface boundary**, not the concrete type. Each repository has an interface in the service it serves.
- **No globals.** Pass dependencies through constructors. `NewOrderService(db, redis, publisher, logger)`.
- **Goroutine leaks are bugs.** Every `go func()` must have a `ctx.Done()` exit.

---

## 5. Frontend Conventions

- **Tailwind v4 utilities only.** No `style={{...}}`, no `*.module.css`, no `styled-components`, no `@emotion`. Exception: dynamic CSS variables for theme tokens.
- **shadcn primitives only.** Never raw `<button>`, `<input>`, `<dialog>`. Always `<Button>`, `<Input>`, `<Dialog>` from `components/ui/`.
- **Server state via TanStack Query.** Never call `fetch` in `useEffect`. `useQuery({ queryKey: ['products', filters], queryFn: api.products.list })`.
- **Client state via Zustand.** One slice per concern. Don't put server data in Zustand.
- **Forms via React Hook Form + Zod.** Schema → form values → API.
- **Never call Supabase with service-role key from frontend.** Frontend gets the anon key only.
- **Accessibility:** Radix primitives provide ARIA. Don't override aria-* attributes unless adding semantics.
- **Component file:** one component per file, named export matching filename.

---

## 6. Mandatory Per Mutation (Backend)

Every state-changing handler MUST:

1. **Wrap in OTel span.** `ctx, span := tracer.Start(ctx, "order.create"); defer span.End()`.
2. **Emit audit event in same transaction.** `audit.Emit(ctx, audit.Event{Service: "order", Entity: "order", EntityID: id, Action: "created", BeforeState: nil, AfterState: order, ActorID: claims.UserID, ActorRole: claims.Role})`.
3. **Publish business event (if applicable) via transactional outbox.** Never directly to RabbitMQ from inside a transaction — write to `outbox` table; the outbox publisher goroutine ships it.

Missing any of these = blocked PR.

---

## 7. Mandatory Per Supabase Table

Every table created in a migration MUST include:

1. **RLS enabled.** `ALTER TABLE <t> ENABLE ROW LEVEL SECURITY;`
2. **At least one policy.** Deny-by-default — explicit `FOR SELECT`, `FOR INSERT`, `FOR UPDATE`, `FOR DELETE` policies.
3. **RLS test.** In the same migration file or a sibling `*_test.sql`, set `SET LOCAL ROLE anon` / `SET LOCAL ROLE authenticated` and verify expected access/denial.

Service-role key bypasses RLS — only backend services use it, never the frontend.

---

## 8. Mandatory Per Service

Every Go service exposes:

- `GET /healthz` → 200 if process is alive.
- `GET /readyz` → 200 if DB + Redis + RabbitMQ reachable, 503 otherwise. Used for Fly.io readiness checks.
- `GET /metrics` → Prometheus metrics (chi middleware).
- **Graceful shutdown:** `signal.NotifyContext(ctx, syscall.SIGINT, syscall.SIGTERM)`; on signal, stop accepting requests, drain in-flight, close DB/Redis/RabbitMQ.
- **Structured request log per request.** Method, path, status, latency_ms, request_id, user_id (if authed), trace_id.

---

## 9. Migrations

- Tool: `golang-migrate/migrate`.
- File names: `<NNN>_<snake_name>.up.sql` and `<NNN>_<snake_name>.down.sql`.
- **Down must reverse up.** Drop tables, drop indices, drop policies.
- Migrations live in `services/<svc>/migrations/`.
- One logical change per migration. Don't bundle "add column + add policy + add index" into one file unless they're coupled.

---

## 10. Secrets

- **Never in code, never in commits.** All secrets via env vars.
- Production: `flyctl secrets set KEY=value -a <app>`.
- Local dev: `.env.local` (gitignored). A `.env.example` is committed with placeholder keys.
- Service-role keys (Supabase, Resend, Razorpay) live only in backend service env. Anon/public keys may be in frontend env (`VITE_*` prefix).
- Validate required secrets at startup; fail fast if missing.

---

## 11. Commit Format

Conventional Commits — `<type>(<scope>): <subject>`.

| type | when |
|---|---|
| feat | new feature |
| fix | bug fix |
| refactor | restructure, no behaviour change |
| docs | docs only |
| test | tests only |
| chore | tooling / deps |
| perf | perf improvement |
| ci | CI config |

Subject ≤ 50 chars, imperative mood ("add" not "added").

Body MUST include `Implements prompt <NN>` line referencing the prompt that drove this commit. Example:

```
feat(catalog): add product search endpoint via Elasticsearch

Wires GET /products?q=... to the catalog ES index with pagination
and facet support. Cache miss falls through to ES; cache populated
on first read with 5min TTL.

Implements prompt 27.
```

---

## 12. Pre-Commit Gate

Before every commit, run locally:

```sh
# Backend
golangci-lint run ./...
go test ./...

# Frontend
pnpm lint
pnpm test
pnpm tsc --noEmit
```

All must pass. CI re-runs the same on PR.

---

## 13. Done Checklist (Per Prompt)

Each prompt file ends with a `## Done When` checkbox list. Before claiming a prompt complete:

- [ ] All checklist items ticked.
- [ ] Pre-commit gate green.
- [ ] Audit emit added for every mutation (backend).
- [ ] OTel span on every handler (backend).
- [ ] RLS policy + test on every new Supabase table.
- [ ] Visual matches mockup (UI prompts).
- [ ] Commit message references prompt number.

If you cannot tick a box, **do not mark the prompt done.** Either fix it or stop and ask for clarification.

---

## 14. Execution Order Per Prompt (Vertical Slice)

Within any prompt that builds endpoints or screens, **do one slice at a time, end to end**, before starting the next slice. Never build all handlers, then all services, then all repos — that order kills the feedback loop and burns AI context.

### Backend slice (repeat per endpoint listed in the prompt)

Complete all 8 layers below for endpoint #1 before starting endpoint #2.

1. **Route registration** — add the chi route in `cmd/main.go`, pointing at a new empty handler stub.
2. **Handler stub** — `internal/handler/<x>.go`, an empty function returning `http.StatusNotImplemented`. `go build` must pass.
3. **Model / DTO** — `internal/model/<x>.go`, request + response structs with `validate:` tags.
4. **Repository method** — `internal/repository/<x>.go`, the pgx / redis / amqp / es call. Add tests next to it.
5. **Service method** — `internal/service/<x>.go`, wires the repo + applies the business rule.
6. **Handler fill** — parse + validate request → call service → write response envelope via `pkg/response`.
7. **Tests** — `handler_test.go` (mocked service) + `service_test.go` if logic is non-trivial.
8. **Audit emit + OTel span** — wrap mutation handlers per §6.

After step 8, `golangci-lint run && go test ./...` must be green. Commit. Then loop back to step 1 for the next endpoint.

### Frontend slice (repeat per screen listed in the prompt)

1. **Route** — `router.tsx`, add the route, point at a placeholder component.
2. **Page shell** — `pages/<X>.tsx`, return a hello-world heading. Verify the route renders.
3. **API client** — `api/<x>.ts`, function signature returning a typed promise (no body yet).
4. **Hook** — `useQuery` / `useMutation` wrapping the API call.
5. **Component breakdown** — split into sub-components inside `components/<feature>/`.
6. **Styling pass** — Tailwind utilities + shadcn primitives, match the mockup.
7. **Form + validation** (if applicable) — React Hook Form + Zod schema.
8. **Error / loading / empty states** — explicit handling, never hidden behind a generic spinner.
9. **Accessibility check** — keyboard nav, focus order, ARIA on any custom widgets.

Each step compiles and renders something visible. Never ship a half-wired page.

---

## 15. AI Prompting Pattern (Step-by-Step)

To avoid exhausting AI token budgets, ask the AI for **one step at a time** rather than implementing the whole prompt in one call.

### Template

> Context: <paste the full contents of `prompts/prompts/NN-<name>.md`>
> Current step: <number from §14> — <step name>.
> Do: <one-sentence scope>.
> Do NOT: implement anything beyond this step.

### Example — building prompt 18 endpoint `GET /profile/me`

**Message 1**
> Context: <paste prompt 18>
> Current step: 1 — route registration only.
> Do: add chi route `GET /profile/me` in `services/identity/cmd/main.go`, pointing at a new empty handler stub in `internal/handler/profile.go`.
> Do NOT: implement handler body, model, repository, or service.

You type / review / commit, then:

**Message 2**
> Step 2: handler stub only. Make `GetProfile(w, r)` return `http.StatusNotImplemented`. Build must pass.

**Message 3**
> Step 3: model only. Define `Profile` struct + `UpdateProfileRequest` DTO in `internal/model/profile.go` matching the schema in prompt 17.

…continue through steps 4-8.

### When AI overreaches

Reply: "Stop. Only step <N>. Remove the rest."

### When AI is missing context

Paste the relevant upstream prompt (e.g., prompt 17 schema) alongside the current step. **Do NOT** paste unrelated prompts — keeps the AI focused and the context cheap.

---

## 16. Asking for Help

If a prompt is ambiguous, conflicts with this file, or requires a decision not yet made, **stop and ask** in a comment on the prompt file. Do not invent. Do not "make a reasonable choice and proceed silently" — that is how stacks drift.

---

## 17. Forbidden

- Changing the locked stack (see §2).
- Skipping RLS on a Supabase table.
- Silent error handling (`_ = err`, empty `catch`).
- `any` / `interface{}` in TypeScript or Go without justification.
- Console.log in committed frontend code.
- Inline styles or CSS modules in frontend.
- `useEffect` + `fetch` for server data.
- Mutating props or state directly (use immutable patterns).
- Bypassing the outbox pattern when publishing business events.
- Bypassing audit emit on mutations.
- Implementing the whole prompt in one AI call (see §15).
- Building all handlers, then all services, then all repos (see §14 — use vertical slices).
