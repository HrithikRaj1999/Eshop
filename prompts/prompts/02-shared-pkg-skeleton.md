# 02 — Shared pkg/ Skeleton

Read AGENTS.md first and follow strictly.

## Feature
Shared Go libraries used by every service.

## Sub-Feature / Component
Package stubs and interfaces for: `auth`, `db`, `events`, `audit`, `obs`, `ratelimit`, `response`, `config`, `chi` (middleware).

## Pre-requisites
- Completed: 01

## Implementation Steps
1. `cd pkg && go mod init github.com/<org>/eshop/pkg`.
2. Create sub-packages with stub interfaces only (no implementation yet):
   - `pkg/auth/` — `VerifyJWT(ctx, token) (Claims, error)` interface.
   - `pkg/db/` — `NewPool(cfg)` returning `*pgxpool.Pool`.
   - `pkg/events/` — `Publisher` interface (`Publish(ctx, exchange, key, payload)`), `Consumer` interface.
   - `pkg/events/types.go` — event constants (`UserRegistered`, `OrderCreated`, etc.).
   - `pkg/audit/` — `Emit(ctx, Event)` function; `Event` struct with all fields from `implementation_plan.md` §Audit.
   - `pkg/obs/logger.go` — zerolog factory `Logger(ctx)`.
   - `pkg/obs/metrics.go` — Prometheus registry + standard RED histograms.
   - `pkg/obs/tracer.go` — OTel SDK init + global propagator.
   - `pkg/ratelimit/` — `SlidingWindow` struct with `Allow(ctx, key) bool` method.
   - `pkg/response/` — JSON envelope `{success, data, error, meta}`.
   - `pkg/config/` — env loader using `kelseyhightower/envconfig`.
   - `pkg/chi/` — common middleware (request-id, logger, tracer, recover, CORS).
3. Each package has a `doc.go` with a one-paragraph package comment.
4. Add unit-test stubs to lock interface signatures.
5. Add `pkg` to `go.work`.

## Files to Create / Modify
- `pkg/go.mod`
- `pkg/{auth,db,events,audit,obs,ratelimit,response,config,chi}/*.go`
- `go.work` (add `./pkg`)

## Testing
- **Unit**: each package compiles standalone (`go build ./...`).
- **Manual**: `go test ./pkg/...` runs (even if empty).

## Done When
- [ ] All packages compile.
- [ ] `go test ./pkg/...` exits 0.
- [ ] No package depends on a service package.
- [ ] Interfaces documented in `doc.go`.
