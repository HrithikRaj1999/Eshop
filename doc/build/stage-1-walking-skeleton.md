# Stage 1 — Walking Skeleton

**Goal:** ONE feature, end-to-end, ugly-but-real. **Product list + create**:
React page → HTTP → Go service (MVC) → Postgres → back to screen. **No** auth,
events, search, gateway, outbox yet. Prove the pipe; build confidence.

**Why catalog first:** simplest CRUD, visible immediately, no dependency on auth
or payments. Only **one service exists** at this stage.

**Roles:** Backend builds the catalog vertical. Frontend builds the page. DevOps
keeps `make dev` healthy + sets up `go.work` lint.

---

## 1.0 Foundation (Backend + DevOps) — prompts [01](../../prompts/prompts/01-monorepo-init.md), [02](../../prompts/prompts/02-shared-pkg-skeleton.md)
- `go.work` + `services/catalog/go.mod` + `pkg/go.mod`. Module path `github.com/<org>/eshop/...`.
- Minimal shared `pkg/` — only what's needed now: `pkg/config` (env), `pkg/response` (JSON envelope), `pkg/obs/logger` (zerolog), `pkg/db` (pgx pool). Skip events/audit/auth/ratelimit/ES — later stages.
- `.golangci.yml`.

## 1.1 API contract (Backend + Frontend agree first)
```
GET  /products            -> { data: [ {id, title, price, description} ], error: null }
POST /products  {title, price, description}  -> { data: {id, ...}, error: null }
```

## 1.2 Backend vertical (one endpoint at a time) — prompts [21](../../prompts/prompts/21-catalog-skeleton.md), [22](../../prompts/prompts/22-catalog-schema-rls.md), [23](../../prompts/prompts/23-catalog-product-crud.md)
Build `GET /products` fully, then `POST /products`. Per endpoint, walk the MVC layers:

```
services/catalog/
├── cmd/main.go                 # pgx pool + chi router + mount routes + :8082
└── internal/
    ├── model/product.go        # Product struct + CreateProductRequest (validate tags)
    ├── repository/product.go   # pgx: ListProducts, CreateProduct
    ├── service/product.go      # business rules (trivial now)
    └── handler/product.go      # parse → call service → response.JSON
```
- Migration: `catalog` schema + `products` table (`golang-migrate`).
- **Skip RLS for now** (no auth yet) — add in Stage 3. Note it as TODO.
- Keep it plain: no events, no ES, no cache.

## 1.3 Frontend page (parallel) — prompts [80](../../prompts/prompts/80-frontend-init.md), [84](../../prompts/prompts/84-buyer-storefront.md)
- Vite + React + TS + Tailwind init.
- `api/products.ts` → typed `list()` / `create()` against the contract.
- TanStack Query `useQuery(['products'])`; a simple list page + a create form (RHF + Zod).
- Point `VITE_API_URL` at `http://localhost:8082` (calling catalog **directly** — no gateway yet).

## Local verify
```bash
make dev                                  # postgres up
migrate -path services/catalog/migrations -database "$DB_URL" up
go run ./services/catalog &               # :8082
curl localhost:8082/products              # []
curl -XPOST localhost:8082/products -d '{"title":"Tee","price":499,"description":"x"}'
cd frontend && pnpm dev                    # open page → see product, add one
```

## Exit gate
- [ ] `GET /products` + `POST /products` work via curl.
- [ ] React page lists products and the create form adds one (visible on screen).
- [ ] MVC layers cleanly separated (handler/service/repository/model).
- [ ] `golangci-lint` + `go test ./...` (repo + service tests) green.
- [ ] Commit: `feat(catalog): product list + create (walking skeleton)`.

## Senior-dev note
This is the template for every later slice. Once a junior can do this loop —
contract → migration → repo → service → handler → page → see it — the rest is
repetition with growing depth. Don't add a single production pattern until this
walks.
