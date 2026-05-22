# Eshop — Production-Grade Microservices Learning Build

## Context

User wants to learn deep multi-tier microservice orchestration (Amazon/Flipkart-style) on a $0-$5/month budget. Existing `implementation_plan.md` chose AWS Lambda + Neon + SQS/SNS + Razorpay. Five gaps blocked the stated learning goals:

1. **Auth/DB mismatch** — user explicitly said "Supabase role based" but plan used Neon + custom JWT.
2. **Lambda hides orchestration** — cold starts hurt checkout UX; Lambda-to-Lambda sync is anti-pattern, not how Amazon scales.
3. **SQS/SNS opaque** — no UI to *feel* message flow; user said wants to visualise queues.
4. **No audit log design** — user asked "what changed and who changed" explicitly; old plan ignored.
5. **No observability** — production-grade requires logs/metrics/traces; missing.

This plan locks a fixed tool stack (no swaps mid-dev), centred on always-on containers + Supabase RBAC + RabbitMQ (with management UI) + a dedicated Audit Service driven by events + Grafana Cloud observability. Deploy model: a **10-box ephemeral multi-host fleet on Hetzner Cloud, provisioned by Terraform** (one VPS per service), so the build doubles as hands-on practice in multi-host deploy, private networking, and IaC. Cost target: **~$2–3/month ephemeral** — Hetzner bills hourly, the fleet is `make up`/`make down` per session, every other layer free tier. This is a learning deployment (one instance per service), **not HA**.

---

## Locked Stack (Final — No Changes Allowed)

### Compute & Hosting
| Layer | Tool | Cost | Reason |
|---|---|---|---|
| Container hosts | **Hetzner Cloud — 10× VPS** (9× `cax11` 4GB ARM + 1× `cax21` 8GB for search) | **~$0.06/hr (~$2–3/mo ephemeral)** | One VPS per service on a private network. Hourly billing; `terraform destroy` after each session. Multi-host = the learning goal. |
| Provisioning (IaC) | **Terraform** (`hetznercloud/hcloud`) | Free | Declarative fleet via `for_each` over a service map; `apply`/`destroy` = up/down. |
| Ingress / TLS | **Cloudflare Tunnel** (`cloudflared` on gateway box) | Free | Outbound tunnel, no public ports; TLS at Cloudflare edge (replaces Caddy). |
| Frontend hosting | **Cloudflare Pages** | Free | Edge cached React SPA |
| CDN + DNS + DDoS edge | **Cloudflare** | Free | Auto DDoS scrubbing, WAF, edge rate-limiting |
| Image storage | **Cloudflare R2** | 10GB free, zero egress | S3-compatible image hosting |

### Data & State
| Layer | Tool | Cost | Reason |
|---|---|---|---|
| Primary DB + Auth + RLS + Realtime | **Supabase** | Free Tier | Postgres instance with strict per-service role isolation. Access controlled via schema permissions and routed through Supabase transaction pooler. |
| Cache + cart + rate-limit | **Redis (on `msgcache` box)** | Free | Container on the dedicated msgcache VPS, reached over the private network. No Upstash command caps. |
| Search engine | **Elasticsearch (ES 8.x, on `search` box)** | Free | `ES_JAVA_OPTS="-Xms1g -Xmx1g"` (1GB heap) on the larger `cax21` 8GB box. |

### Messaging
| Layer | Tool | Cost | Reason |
|---|---|---|---|
| Message broker | **RabbitMQ (on `msgcache` box)** | Free | Container on the dedicated msgcache VPS. Includes Management UI. Avoids CloudAMQP message caps. |

### External Services
| Layer | Tool | Cost | Reason |
|---|---|---|---|
| Payments | **Razorpay** | Test mode free; 2% per live txn | INR-native, UPI/netbanking |
| Email | **Resend** | 3K emails/month free | Modern transactional email, React templates |

### Observability
| Layer | Tool | Free Tier |
|---|---|---|
| Logs | **Grafana Loki** (via Grafana Cloud) | 50GB/month, 14-day retention |
| Metrics | **Grafana Mimir/Prometheus** | 10K series |
| Traces | **Grafana Tempo** | 50GB/month |
| Dashboards | **Grafana Cloud** | Free tier |

### Backend Language & Libraries (Go 1.22+)
| Concern | Library |
|---|---|
| HTTP router | `go-chi/chi/v5` |
| Postgres driver | `jackc/pgx/v5` |
| Redis client | `redis/go-redis/v9` |
| RabbitMQ client | `rabbitmq/amqp091-go` |
| JWT (verify Supabase token) | `golang-jwt/jwt/v5` |
| Validation | `go-playground/validator/v10` |
| Structured logging | `rs/zerolog` |
| Tracing | `go.opentelemetry.io/otel` + OTLP exporter |
| Metrics | `prometheus/client_golang` |
| Migrations | `golang-migrate/migrate` |
| Testing | `stretchr/testify` + `ory/dockertest` |
| Linter | `golangci-lint` |

### Frontend Stack
| Concern | Tool |
|---|---|
| Framework | React 19 + Vite 5 + TypeScript 5 |
| Router | React Router v7 (data router mode) |
| Server state | TanStack Query v5 |
| Client state | Zustand |
| UI primitives | shadcn/ui (Radix-based, accessible) |
| Styling | Tailwind CSS v4 |
| Forms | React Hook Form + Zod |
| Supabase SDK | `@supabase/supabase-js` |
| Razorpay | `razorpay-checkout.js` (browser SDK) |

### Tooling
| Concern | Tool |
|---|---|
| Containerisation | Docker (multi-stage Alpine builds); images to GHCR |
| Fleet provisioning (IaC) | **Terraform** (`hetznercloud/hcloud`) — `infra/terraform/`, 10 boxes via `for_each` |
| Per-box bootstrap | cloud-init scripts (`infra/terraform/cloud-init/*.sh.tftpl`) install Docker + run the box's container(s) |
| Ingress | Cloudflare Tunnel (`cloudflared`) |
| CI/CD | GitHub Actions — build + push images on `main`; deploy = recreate/refresh fleet |
| Secrets | per-box `/opt/eshop/.env` delivered out-of-band; `TF_VAR_hcloud_token` via env |
| Local Dev | Docker Compose (`infra/docker-compose.yml`) — all services + Redis, RabbitMQ, ES, Kibana, Mailhog on one machine |

---

## Architecture

```mermaid
graph TB
    subgraph Edge["Cloudflare (Edge / DDoS / WAF)"]
        CF[Cloudflare DNS + CDN + Rate Limit]
        CP["Pages — React SPA"]
        R2["R2 — Images"]
    end

    subgraph Fleet["Hetzner Fleet — 10 ephemeral VPS, private net 10.0.1.0/24, Terraform"]
        TUN["cloudflared Tunnel<br/>(outbound, on gateway box)"]
        GW["gateway .10<br/>Gateway Service"]
        IDP["identity .11"]
        CAT["catalog .12"]
        CART["cart .13"]
        ORD["order .14"]
        INV["inventory .15"]
        POST["postpurchase .16"]
        NOTIF["workers .17<br/>Notification Consumer"]
        AUDIT["workers .17<br/>Audit Service"]

        REDIS[("msgcache .18<br/>Redis")]
        RMQ[("msgcache .18<br/>RabbitMQ + Mgmt UI")]
        ES[("search .19<br/>Elasticsearch")]
        KIB["search .19<br/>Kibana"]
    end

    subgraph Managed["Managed Free Tiers"]
        SUPA[("Supabase<br/>Postgres + Auth + RLS")]
    end

    subgraph Obs["Observability"]
        GRAF[Grafana Cloud<br/>Loki + Mimir + Tempo]
    end

    CF --> CP
    CF -->|tunnel| TUN
    TUN --> GW
    GW -->|private net| IDP & CAT & CART & ORD & INV & POST
    IDP & CAT & ORD & POST -->|publish events| RMQ
    RMQ -->|consume| NOTIF
    RMQ -->|consume audit.*| AUDIT
    IDP & CAT & ORD & INV & POST -->|Supabase pooler (6543)| SUPA
    AUDIT --> SUPA
    AUDIT --> ES
    CART --> REDIS
    GW --> REDIS
    CAT --> ES
    CAT --> R2
    ES --> KIB
    GW & IDP & CAT & CART & ORD & INV & POST & NOTIF & AUDIT -.OTLP.-> GRAF
```

---

## The 9 Services

### 1. Gateway Service (always-on)

Single ingress. Verifies Supabase JWT, enforces per-user rate limits in Redis (per-IP limiting handled at Cloudflare edge), routes to backend services, emits structured request logs + traces.

| Route | Backend |
|---|---|
| `/auth/*` | → Supabase Auth directly (login/register/reset via Supabase SDK on frontend) |
| `/profile/*` | → Identity Service |
| `/products/*`, `/categories/*` | → Catalog Service |
| `/cart/*` | → Cart Service |
| `/orders/*` | → Order Service |
| `/inventory/*` | → Inventory Service |
| `/returns/*`, `/replacements/*` | → Post-Purchase Service |
| `/admin/audit/*` | → Audit Service (admin-only via RLS) |

**Middleware chain**: `RequestID → Logger → Tracer → CORS → JWT-verify → RBAC → Per-user rate-limit (100/min) → Proxy`

**Per-IP rate-limit**: enforced at **Cloudflare edge** (10K free rules/day) — runs before requests reach the VPS. Preserves local CPU quota.
**Per-user rate-limit (Gateway)**: Redis sliding window (`INCR` + `EXPIRE` on `rl:user:{id}:{minute}`) — only authenticated requests, much lower volume.

### 2. Identity Service (always-on)

User profile beyond Supabase Auth's `auth.users` table. Supabase Auth handles login/JWT/password reset directly from the SPA. Identity wraps profile mutations.

| Endpoint | Method | Role | Description |
|---|---|---|---|
| `/profile/me` | GET/PUT | Any | Get/update extended profile |
| `/admin/users` | GET | Admin | List users (queries Supabase via service role key) |
| `/admin/users/:id/block` | PUT | Admin | Set `is_blocked=true` → publishes `user.blocked` |
| `/admin/users/:id` | DELETE | Admin | Soft delete → publishes `user.deleted` |

**DB**: Supabase `public.profiles` (FK to `auth.users.id`). RLS: users see/edit own row; admins see all.
**Publishes**: `user.registered`, `user.blocked`, `user.deleted` to `events` topic exchange.

### 3. Catalog Service (always-on)

Products, categories, search. Listings live immediately; admin moderates after.

| Endpoint | Method | Role | Description |
|---|---|---|---|
| `/products` | GET | Public | Search via Elastic (q, filters, facets) |
| `/products/:id` | GET | Public | Detail (Redis cache, 5min TTL) |
| `/products` | POST | Merchant | Create → indexes to ES, publishes `product.created` |
| `/products/:id` | PUT/DELETE | Merchant (own) | Update/delete → ES sync, publishes event |
| `/categories` | GET | Public | List (Redis cache, 1hr TTL) |
| `/categories` | POST/DELETE | Admin | Manage |
| `/upload/image` | POST | Merchant | Presigned PUT to R2, returns CDN URL |
| `/admin/products` | GET/DELETE | Admin | Moderate |

**DB**: Supabase `catalog` schema — `products`, `categories`, `product_categories`.
**RLS**: merchants edit own products only (`auth.uid() = merchant_id`).
**Search**: Self-hosted Elasticsearch index `products-v1` — sync on write (dual-write pattern with retry queue for failures).
**Cache**: Local Redis `prod:{id}` 5min TTL.

### 4. Cart Service (always-on)

Redis-only. No SQL.

| Endpoint | Method | Role | Description |
|---|---|---|---|
| `/cart` | GET | Buyer | Read `cart:{userId}` hash |
| `/cart/items` | POST | Buyer | HSET item |
| `/cart/items/:productId` | PUT | Buyer | Update qty |
| `/cart/items/:productId` | DELETE | Buyer | HDEL |
| `/cart` | DELETE | Buyer | DEL key |

**Storage**: Local Redis hash `cart:{userId}`, TTL 7 days, reset on each write.

### 5. Order Service (always-on)

Checkout, Razorpay integration, lifecycle, tracking.

| Endpoint | Method | Role | Description |
|---|---|---|---|
| `/orders/checkout` | POST | Buyer | **Idempotent (`X-Idempotency-Key` header)** → validate cart → reserve inventory → create Razorpay order → return payment params |
| `/orders/webhook/razorpay` | POST | System | Signature verify → on `payment.captured`: write `payment.captured` to **outbox** in same tx as order paid; outbox worker drives inventory deduct + cart clear with exponential backoff + DLQ; publish `order.created` |
| `/orders` | GET | Buyer | Own history (paginated) |
| `/orders/:id` | GET | Buyer | Detail (incl. tracking) |
| `/orders/:id/tracking` | PUT | Merchant | Add tracking number + provider → publishes `order.shipped` |
| `/orders/:id/status` | PUT | Merchant | Update status → publishes `order.delivered` etc. |
| `/orders/export` | POST | Buyer | Async heavy export → publishes to `exports` queue, returns 202 + job_id |
| `/admin/orders` | GET | Admin | All orders |
| `/admin/orders/analytics` | GET | Admin | Revenue, top sellers |

**DB**: Supabase `orders` schema — `orders`, `order_items`, `payments`, `shipment_tracking`, `export_jobs`.
**RLS**: buyers see own orders, merchants see orders containing own products, admins see all.
**Outbox pattern**: writes to `orders.outbox` table in same transaction as order creation; a goroutine polls and publishes to RabbitMQ, marking sent — guarantees event delivery even if RabbitMQ is down.
**Idempotency**: Razorpay webhook keyed by `payment_id` in `payments.processed` set (Redis).

### 6. Inventory Service (always-on)

Stock with row-level locks to prevent overselling.

| Endpoint | Method | Role | Description |
|---|---|---|---|
| `/inventory/:productId` | GET | Internal | Current stock |
| `/inventory/:productId` | PUT | Merchant | Update stock |
| `/inventory/reserve` | POST | Internal | `SELECT ... FOR UPDATE` → INSERT into `stock_reservations` (TTL 15min) |
| `/inventory/release` | POST | Internal | DELETE reservation (payment failed/timeout) |
| `/inventory/deduct` | POST | Internal | Confirm reservation → decrement stock atomically |
| `/inventory/merchant` | GET | Merchant | Own stock levels |
| `/admin/inventory/low-stock` | GET | Admin | Low-stock report |

**DB**: Supabase `inventory` schema — `stock`, `stock_reservations`.
**Critical**: `BEGIN; SELECT qty FROM stock WHERE product_id = $1 FOR UPDATE; ... COMMIT;` prevents race.

### 7. Post-Purchase Service (always-on)

Returns, replacements, refunds via Razorpay.

| Endpoint | Method | Role | Description |
|---|---|---|---|
| `/returns` | POST | Buyer | Initiate (must be within return window) |
| `/returns` | GET | Buyer | Own returns |
| `/returns/merchant` | GET | Merchant | Returns for own products |
| `/returns/:id/approve` | PUT | Merchant | Approve → publishes `return.approved` |
| `/returns/:id/refund` | POST | Merchant | Razorpay refund API → publishes `refund.processed` |
| `/replacements` | POST | Buyer | Request replacement |
| `/admin/returns` | GET | Admin | All returns |

**DB**: Supabase `postpurchase` schema.

### 8. Notification Consumer (always-on)

No HTTP. Subscribes to `events` exchange with binding key `*.created`, `*.shipped`, `*.delivered`, `return.*`, `refund.*`, `user.blocked`. Sends Resend emails via React Email templates.

**DB**: Supabase `notifications.email_logs` (recipient, template, status, message_id, error).
**Retry**: failed sends republish to `events.notification.dlq` after 3 attempts.

### 9. Audit Service (always-on) **[NEW — answers your "who changed what" requirement]**

No HTTP except admin read endpoints. Subscribes to `audit.events` topic exchange with binding `#` (all keys). Every state-changing handler in every service publishes:

```json
{
  "service": "order",
  "entity_type": "order",
  "entity_id": "ord_abc123",
  "action": "status_updated",
  "actor_id": "usr_xyz",
  "actor_role": "merchant",
  "before_state": {"status": "paid"},
  "after_state": {"status": "shipped"},
  "diff": {"status": ["paid", "shipped"]},
  "ip_address": "203.0.113.5",
  "user_agent": "Mozilla/...",
  "request_id": "req_abc",
  "occurred_at": "2026-05-19T10:32:01Z"
}
```

| Endpoint | Method | Role | Description |
|---|---|---|---|
| `/admin/audit` | GET | Admin | Paginated audit feed with filters (actor, service, entity_type, date range) |
| `/admin/audit/entity/:type/:id` | GET | Admin | Full history of a single entity |
| `/admin/audit/search` | POST | Admin | Full-text search via Elastic |

**Storage**: Supabase `audit.events` table (primary, queryable) + Elasticsearch `audit-v1` index (full-text + faceted search via Kibana).
**Retention**: 90 days in Postgres, 1 year in Elastic.
**Visualization**: Kibana dashboard for live audit timeline. Admin panel in React mirrors this.

---

## Event Catalogue (RabbitMQ)

Topic exchange `events` (business events) + topic exchange `audit.events` (every mutation, including reads of sensitive admin endpoints).

| Routing Key | Producer | Consumers |
|---|---|---|
| `user.registered` | Identity | Notification (welcome email), Audit |
| `user.blocked` | Identity | Notification (suspension email), Audit |
| `product.created` | Catalog | Audit |
| `product.deleted` | Catalog | Audit |
| `order.created` | Order | Notification (confirmation), Audit |
| `order.shipped` | Order | Notification (tracking link), Audit |
| `order.delivered` | Order | Notification, Audit |
| `return.approved` | Post-Purchase | Notification, Audit |
| `refund.processed` | Post-Purchase | Notification, Audit |
| `export.ready` | Order (worker) | Notification (download link), Audit |

Plus `audit.{service}.{entity}.{action}` published by every service for every mutation.

---

## Production Patterns Covered (Learning Goals)

| Pattern | Where Learned |
|---|---|
| API Gateway with auth + rate-limit | Gateway Service |
| RBAC via Postgres RLS | Every Supabase table |
| Event-driven async (pub/sub) | RabbitMQ topic exchanges |
| Outbox pattern (guaranteed delivery) | Order Service `outbox` table + poller |
| Idempotency keys | Razorpay webhook dedup in Redis |
| Atomic reservations (prevent oversell) | Inventory `SELECT FOR UPDATE` |
| Distributed tracing | OpenTelemetry across all services |
| Structured JSON logging | zerolog → Loki |
| Health/readiness probes | `/healthz`, `/readyz` on every service |
| Graceful shutdown | `signal.NotifyContext` + drain in Go |
| Circuit breaker | `sony/gobreaker` on inter-service HTTP calls |
| Async heavy work (job queue) | Order exports → `exports` queue → worker |
| CDC / audit log | Audit Service consuming all mutation events |
| Search indexing pipeline | Catalog write → ES with retry queue |
| Cache-aside pattern | Redis for products/categories |
| DDoS multi-layer defence | Cloudflare edge + Gateway Redis limits + Supabase RLS |

---

## DDoS / Abuse Defence (6 Layers)

1. **Cloudflare edge** — automatic L3/L4 DDoS scrubbing (free, always-on).
2. **Cloudflare WAF** — free managed rules (OWASP top 10 patterns).
3. **Cloudflare Rate Limiting (per-IP)** — 10K free rules/day at edge; `/api/*` capped at 1000/min/IP. Primary IP defence — absorbs volumetric abuse at the edge before it reaches the VPS, sparing local CPU.
4. **Gateway per-user sliding window** — Redis `rl:user:{id}:{min}` capped at 100/min/user; authenticated requests only.
5. **Supabase RLS** — final defence: even if auth bypassed, RLS prevents cross-tenant data access.
6. **Razorpay webhook HMAC verify** — `X-Razorpay-Signature` checked before any side effect.

---

## Project Structure

```
Eshop/
├── infra/
│   ├── terraform/                    # Hetzner fleet IaC: 10 VPS via for_each, private net, cloud-init, Makefile up/down
│   ├── grafana/                      # Dashboards + alert configs
│   └── docker-compose.yml            # Local dev: all services on one machine
├── doc/architechture.md              # Full architecture + cost model + diagrams
├── pkg/                              # Shared Go libs
│   ├── auth/                         # Supabase JWT verify
│   ├── chi/                          # Common middleware (logger, tracer, recover)
│   ├── config/                       # Env loader (envconfig)
│   ├── db/                           # pgx connection pool
│   ├── events/
│   │   ├── publisher.go              # RabbitMQ publisher with outbox support
│   │   ├── consumer.go               # Consumer base with retry + DLQ
│   │   └── types.go                  # Event constants + DTOs
│   ├── audit/
│   │   └── emit.go                   # Helper: emit audit event from any handler
│   ├── obs/
│   │   ├── logger.go                 # zerolog wired to Loki
│   │   ├── metrics.go                # Prometheus registry
│   │   └── tracer.go                 # OTel SDK init
│   ├── ratelimit/                    # Redis sliding window
│   └── response/                     # Standard JSON envelope
├── services/
│   ├── gateway/
│   ├── identity/
│   ├── catalog/
│   ├── cart/
│   ├── order/
│   ├── inventory/
│   ├── postpurchase/
│   ├── notification/
│   └── audit/
│       ├── cmd/main.go               # Entry: HTTP + RabbitMQ consumer
│       ├── internal/
│       │   ├── handler/              # /admin/audit endpoints
│       │   ├── consumer/             # audit.# binding processor
│       │   ├── repository/           # Postgres + ES writers
│       │   └── model/
│       ├── migrations/               # golang-migrate SQL
│       └── Dockerfile
├── frontend/
│   ├── src/
│   │   ├── pages/{buyer,merchant,admin}/
│   │   ├── components/ui/            # shadcn-generated
│   │   ├── lib/{api,supabase,razorpay}.ts
│   │   └── hooks/
│   └── vite.config.ts
├── .github/workflows/
│   ├── ci.yml                        # Lint + test on PR
│   └── deploy.yml                    # build + push images, refresh fleet on main
├── Makefile
└── README.md
```

---

## Build Phases

### Phase 0: Setup (Day 1)
- Provision Supabase project, Hetzner Cloud account + API token, Cloudflare R2 + Tunnel, Resend, Grafana Cloud
- Write Terraform fleet in `infra/terraform/` (10 boxes, private net, cloud-init); `make plan` clean
- Setup local Docker Compose (`infra/docker-compose.yml`: Redis, RabbitMQ, ES, Kibana, Mailhog)
- Set up shared `pkg/` Go module

### Phase 1: Gateway + Identity
- Gateway with auth middleware verifying Supabase JWT (JWKS)
- Identity profile endpoints
- Rate-limiting middleware
- Audit emit helper wired
- Health/readiness/metrics endpoints
- `make up` to provision the fleet; verify `/healthz` through the Cloudflare Tunnel

### Phase 2: Catalog
- Supabase schema + RLS policies
- ES index mapping + dual-write
- R2 presigned upload
- Redis cache-aside

### Phase 3: Cart + Inventory
- Redis cart
- Inventory with `SELECT FOR UPDATE`

### Phase 4: Order + Razorpay
- Outbox pattern for reliable events
- Razorpay test integration + webhook with signature verify
- Idempotent webhook handler
- Async export worker

### Phase 5: Post-Purchase + Notification
- Returns/refunds flow
- Resend email templates (React Email)
- DLQ handling

### Phase 6: Audit Service **[critical for your "who changed what"]**
- Consumer with `audit.#` binding
- Postgres + ES dual write
- Admin search endpoints
- Kibana dashboard

### Phase 7: Observability
- OTel SDK in every service
- Loki/Mimir/Tempo wired via OTLP HTTP
- Grafana dashboards: per-service RED metrics (rate/errors/duration), request traces, audit feed

### Phase 8: Frontend
- shadcn-themed buyer storefront, merchant dashboard, admin panel
- Admin Audit page (Realtime subscribe via Supabase Realtime for live feed)
- Cloudflare Pages deploy

### Phase 9: Hardening
- Load test with k6 against gateway
- Chaos test: kill RabbitMQ — confirm outbox replays
- DDoS sim: hey/wrk burst — confirm rate-limit + Cloudflare absorbs
- Run security review agent

---

## Cost Reality

| Layer | Service | Cost | Notes |
|---|---|---|---|
| Compute | Hetzner 10× VPS (9× cax11 + 1× cax21) | **~$0.06/hr** | One box per service. Ephemeral — destroy after each session. ~$0.25/4hr session, ~$2.50/mo at ~10 sessions; **~$40/mo if left on 24/7**. |
| DB + Auth + RLS + Realtime | Supabase | $0 | 500MB Postgres; external, survives `destroy`. |
| Cache + cart + rate-limit | Redis (msgcache box) | $0 | Container on the dedicated msgcache VPS. |
| Message broker | RabbitMQ (msgcache box) | $0 | Container on msgcache VPS. Includes Management UI. |
| Search | Elasticsearch 8.x + Kibana (search box) | $0 | On the cax21 8GB box. 1GB JVM heap. |
| Storage | Cloudflare R2 | $0 | 10GB free tier, no egress fee. |
| Payments | Razorpay | $0 test, 2% live | INR-native. |
| Email | Resend | $0 | 3K/mo free. |
| Logs/metrics/traces | Grafana Cloud | $0 | 50GB/mo free. |
| CDN/DNS/WAF | Cloudflare | $0 | Edge rate-limiting and DDoS protection. |
| Frontend | Cloudflare Pages | $0 | Static React SPA hosting. |

**Total: ~$2–3/mo if you `make down` after each session.** Hetzner bills hourly while a box exists (powered-off still bills — only `terraform destroy` stops it). The cost-control is the destroy habit, not the architecture. Set a Hetzner spend alert as a backstop. Left running 24/7 = ~$40/mo.

---

## Critical Files (to be created)

- `pkg/audit/emit.go` — every handler calls `audit.Emit(ctx, before, after, action)` — single chokepoint guarantees audit coverage
- `pkg/events/publisher.go` — outbox-aware publisher
- `services/gateway/internal/middleware/ratelimit.go` — Redis sliding window
- `services/order/internal/repository/outbox.go` — transactional outbox
- `services/audit/internal/consumer/handler.go` — `audit.#` binding processor
- `services/catalog/internal/search/sync.go` — ES dual-write with retry
- `infra/terraform/{servers,network,variables}.tf` — 10-box fleet IaC (`for_each` over the `services` map)
- `infra/terraform/cloud-init/*.sh.tftpl` — per-box bootstrap (Docker install + run the box's containers)
- `frontend/src/pages/admin/Audit.tsx` — live audit timeline via Supabase Realtime

---

## Verification Plan

### Automated
- `go test ./...` per service; `dockertest` for integration (real PG/Redis/RabbitMQ in container)
- `golangci-lint run` in CI
- Playwright E2E on critical paths: register → list product → buy → ship → return → refund
- k6 load test: 100 RPS sustained for 5 min against gateway

### Manual end-to-end
1. Register buyer + merchant + admin via Supabase Auth UI
2. Merchant lists product → see indexed in Kibana (`GET products-v1/_search`)
3. Buyer searches → finds product (verify Elastic query in trace via Grafana Tempo)
4. Buyer adds to cart → checks Redis: `HGETALL cart:{userId}` in local Redis console
5. Buyer checks out → Razorpay test card → webhook → order.created in local RabbitMQ Mgmt UI exchanges view
6. Notification consumer fires → check Mailhog (local) or Resend dashboard (prod)
7. **Audit verification**: open Kibana audit dashboard → see every mutation timestamped with actor → confirms "who changed what"
8. Merchant adds tracking → buyer sees → audit logs the change
9. Buyer requests return → merchant approves → refund processed → all 3 events visible in audit feed
10. Admin blocks merchant → audit shows `user.blocked` with admin's user_id as actor
11. **DDoS sim**: `hey -z 30s -c 200 https://api.../products` from one IP → expect 429 after 1000 reqs/min, Cloudflare absorbs rest
12. **Trace verification**: open Grafana Tempo → see single request flow from gateway → order → inventory → RabbitMQ → notification → email

### Visualisations to demonstrate learning
- **RabbitMQ Mgmt UI** (`http://rabbitmq.yourdomain.com`): live exchange/queue rates during checkout
- **Kibana** (on the `search` box, reached via SSH tunnel to its private IP — never public): product index inspection + audit search
- **Grafana Cloud**: per-service request rate, error rate, p99 latency
- **Supabase Studio**: SQL editor for RLS testing + Realtime audit feed
- **Local Redis Tools**: live Redis key inspection for cart + rate-limit counters

---

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| Forgot `make down` → runaway bill | Hetzner spend alert as backstop; end-of-session ritual is `make down` + confirm zero servers in console. |
| State lost on `destroy` | By design: Postgres is external (Supabase, survives); ES index rebuilds from Postgres on boot; Redis/RabbitMQ are transient. |
| Single box dies (not HA) | Accepted for a learning stack — recreate via `make up`. Real HA = K8s track, out of scope. |
| Per-box resource exhaustion | Each service has its own box; bump that one box's `server_type` in the `services` map if it gets tight. |
| Supabase 500MB DB filled | Move old audit rows to S3 cold storage after 90 days |
| Razorpay test mode → live | Plan: switch keys after initial KYC; refunds need INR balance |
| Self-hosted ES disk limit | Rotate indices monthly (`products-v1`, `products-v2`); delete old. Monitor disk on the `search` box. |
| Over-broad DB credential | Drop the single Supabase `service_role` superkey for backend paths; each service uses a schema-scoped `BYPASSRLS` role (see Database Role Isolation Detail). Frontend path stays RLS-enforced. |
| ES + Kibana RAM on the search box | ES (1GB heap, ~1.5–2GB RSS) + Kibana (~0.5GB) on the `cax21` 8GB box → comfortable. App boxes run one ~50MB Go service each on 4GB → trivial headroom. Alert on per-box memory > 85%. |

---

## Database Role Isolation Detail

Rather than utilizing a broad, administrative API key or a single superuser credential for all services, each Go microservice connects to the database via its own restricted role.

### Role Model (resolves RLS interaction)

Two distinct access paths, never conflated:

- **Frontend path (anon / authenticated):** Supabase SDK from the browser, carrying the user JWT. RLS policies using `auth.uid()` apply and are the security boundary. This is what §7 (RLS-per-table) protects.
- **Backend service path (per-service roles):** Each Go service connects as its own restricted Postgres role. These roles are granted `BYPASSRLS` **and** scoped to a single schema. RLS does not gate them; authorization on service paths is enforced in the application RBAC middleware (Gateway JWT + role check). Schema-scoped grants give isolation — a compromised `catalog_service_role` cannot touch the `orders` schema.

This replaces the single Supabase `service_role` superkey (which has `BYPASSRLS` over *all* schemas) with least-privilege per-service roles. RLS still fully protects the frontend path; service authz lives in app code, as it already did.

### Postgres Setup Script (Migrations)

Roles are created with **no inline password**. Passwords are set out-of-band after creation (psql `\password`, `ALTER ROLE ... PASSWORD` injected from a CI secret, or the Supabase dashboard) so no credential is ever committed (see §10 of AGENTS.md).

```sql
-- Create least-privilege login roles (passwords set out-of-band, never in committed SQL)
CREATE ROLE catalog_service_role      WITH LOGIN BYPASSRLS;
CREATE ROLE order_service_role        WITH LOGIN BYPASSRLS;
CREATE ROLE inventory_service_role    WITH LOGIN BYPASSRLS;
CREATE ROLE postpurchase_service_role WITH LOGIN BYPASSRLS;
CREATE ROLE identity_service_role     WITH LOGIN BYPASSRLS;
CREATE ROLE audit_service_role        WITH LOGIN BYPASSRLS;

-- Catalog service privileges (schema-scoped isolation)
GRANT USAGE ON SCHEMA catalog TO catalog_service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA catalog TO catalog_service_role;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA catalog TO catalog_service_role;

-- Order service privileges
GRANT USAGE ON SCHEMA orders TO order_service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA orders TO order_service_role;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA orders TO order_service_role;

-- Inventory service privileges
GRANT USAGE ON SCHEMA inventory TO inventory_service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA inventory TO inventory_service_role;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA inventory TO inventory_service_role;

-- Repeat for identity, postpurchase, and audit services...
```

Set passwords in a separate, uncommitted bootstrap step that reads from secrets:
```sql
-- psql -v catalog_pw="$CATALOG_DB_PW" -f set_role_passwords.sql   (file gitignored)
ALTER ROLE catalog_service_role PASSWORD :'catalog_pw';
```

### Connection Routing
- Connection strings point to the **Supabase Transaction Pooler (Supavisor, port 6543)** for pooling. **Verify the pooler username convention before committing** — Supavisor expects `<role>.<project_ref>` as the username (e.g. `catalog_service_role.abcdefgh`), not a bare role name. Confirm custom login roles route through the pooler in your Supabase project; if they do not, use direct Postgres (5432) for service paths:
  `postgres://catalog_service_role.<project_ref>:<pw>@aws-0-<region>.pooler.supabase.com:6543/postgres?sslmode=require`
- These roles carry `BYPASSRLS`, so RLS does not apply on service paths **by design**. Cross-schema isolation comes from the schema-scoped `GRANT`s above, not from RLS. The frontend (anon/authenticated) path remains RLS-enforced.

