# Eshop — Production-Grade Microservices Learning Build

## Context

User wants to learn deep multi-tier microservice orchestration (Amazon/Flipkart-style) on a $0-$5/month budget. Existing `implementation_plan.md` chose AWS Lambda + Neon + SQS/SNS + Razorpay. Five gaps blocked the stated learning goals:

1. **Auth/DB mismatch** — user explicitly said "Supabase role based" but plan used Neon + custom JWT.
2. **Lambda hides orchestration** — cold starts hurt checkout UX; Lambda-to-Lambda sync is anti-pattern, not how Amazon scales.
3. **SQS/SNS opaque** — no UI to *feel* message flow; user said wants to visualise queues.
4. **No audit log design** — user asked "what changed and who changed" explicitly; old plan ignored.
5. **No observability** — production-grade requires logs/metrics/traces; missing.

This plan locks a fixed tool stack (no swaps mid-dev), centred on always-on containers + Supabase RBAC + RabbitMQ (with management UI) + a dedicated Audit Service driven by events + Grafana Cloud observability. Cost target: **flat $5/month** on Fly.io Hobby plan — every other layer free tier. Predictable, no surprise bills, all 9 services always-on (no cold-start risk on Razorpay webhook).

---

## Locked Stack (Final — No Changes Allowed)

### Compute & Hosting
| Layer | Tool | Free Tier | Reason |
|---|---|---|---|
| Container runtime | **Fly.io Hobby ($5/mo flat)** | Unlimited always-on shared-1x-256MB machines | All 9 services always-on. No cold starts. Real Docker. flyctl logs visible. Single predictable bill. |
| Frontend hosting | **Cloudflare Pages** | Unlimited | Edge cached SPA |
| CDN + DNS + DDoS edge | **Cloudflare** | Unlimited | Auto DDoS scrubbing, WAF, rate-limit |
| Image storage | **Cloudflare R2** | 10GB free, zero egress | S3-compatible, no bandwidth bill |

### Data & State
| Layer | Tool | Free Tier | Reason |
|---|---|---|---|
| Primary DB + Auth + RLS + Realtime | **Supabase** | 500MB Postgres, 50K MAU, 2GB egress | True RBAC via Row-Level Security; built-in JWT auth + OAuth; Realtime CDC |
| Cache + cart + per-user rate-limit + session | **Upstash Redis** | 10K cmds/day free → ~$0.20/mo pay-as-you-go | Per-user rate-limit + cart only (IP rate-limit moved to Cloudflare edge to preserve quota). Single region (Mumbai). |
| Search engine | **Self-hosted Elasticsearch on Fly.io** | $0 (10th Fly machine, ~512MB) | Elastic Cloud killed always-free tier in 2024 (now 14-day trial). Self-host ES + Kibana container on Fly. |

### Messaging
| Layer | Tool | Free Tier | Reason |
|---|---|---|---|
| Message broker | **CloudAMQP (RabbitMQ)** | 1M msgs/month, 100 queues, management UI | UI shows exchanges/queues/rates live — user can *feel* messaging |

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
| Containerisation | Docker (multi-stage Alpine builds) |
| Orchestration config | `fly.toml` per service |
| IaC for managed services | Pulumi (TypeScript) for Cloudflare/Supabase/Upstash |
| CI/CD | GitHub Actions (free for public repos) |
| Secrets | `flyctl secrets set` (per service) |
| Local dev | Docker Compose (Postgres + Redis + RabbitMQ + Elasticsearch + Kibana + Mailhog) |

---

## Architecture

```mermaid
graph TB
    subgraph Edge["Cloudflare (Edge / DDoS / WAF)"]
        CF[Cloudflare DNS + CDN + Rate Limit]
        CP["Pages — React SPA"]
        R2["R2 — Images"]
    end

    subgraph Fly["Fly.io Hobby ($5/mo flat — all always-on)"]
        GW["Gateway Service<br/>(always-on)<br/>Auth + per-user rate-limit + Route + CORS"]
        IDP["Identity Service<br/>(always-on)"]
        CAT["Catalog Service<br/>(always-on)"]
        CART["Cart Service<br/>(always-on)"]
        ORD["Order Service<br/>(always-on)"]
        INV["Inventory Service<br/>(always-on)"]
        POST["Post-Purchase Service<br/>(always-on)"]
        NOTIF["Notification Consumer<br/>(always-on)"]
        AUDIT["Audit Service<br/>(always-on)"]
        ES["Elasticsearch + Kibana<br/>(self-hosted, always-on)"]
    end

    subgraph Managed["Managed Free Tiers"]
        SUPA[("Supabase<br/>Postgres + Auth + RLS")]
        REDIS[("Upstash Redis<br/>per-user limits + cart")]
        RMQ[("CloudAMQP<br/>RabbitMQ + Mgmt UI")]
    end

    subgraph Obs["Observability"]
        GRAF[Grafana Cloud<br/>Loki + Mimir + Tempo]
    end

    CF --> CP
    CF -->|api.domain.com| GW
    GW --> IDP & CAT & CART & ORD & INV & POST
    IDP & CAT & ORD & POST -->|publish events| RMQ
    RMQ -->|consume| NOTIF
    RMQ -->|consume audit.*| AUDIT
    IDP & CAT & ORD & INV & POST --> SUPA
    AUDIT --> SUPA
    AUDIT --> ES
    CART --> REDIS
    GW --> REDIS
    CAT --> ES
    CAT --> R2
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

**Per-IP rate-limit**: enforced at **Cloudflare edge** (10K free rules/day) — runs before requests reach Fly. Preserves Upstash quota.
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
**Cache**: Upstash Redis `prod:{id}` 5min TTL.

### 4. Cart Service (always-on)

Redis-only. No SQL.

| Endpoint | Method | Role | Description |
|---|---|---|---|
| `/cart` | GET | Buyer | Read `cart:{userId}` hash |
| `/cart/items` | POST | Buyer | HSET item |
| `/cart/items/:productId` | PUT | Buyer | Update qty |
| `/cart/items/:productId` | DELETE | Buyer | HDEL |
| `/cart` | DELETE | Buyer | DEL key |

**Storage**: Upstash Redis hash `cart:{userId}`, TTL 7 days, reset on each write.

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
3. **Cloudflare Rate Limiting (per-IP)** — 10K free rules/day at edge; `/api/*` capped at 1000/min/IP. Primary IP defence (replaces Redis IP limiting to preserve Upstash quota).
4. **Gateway per-user sliding window** — Redis `rl:user:{id}:{min}` capped at 100/min/user; authenticated requests only.
5. **Supabase RLS** — final defence: even if auth bypassed, RLS prevents cross-tenant data access.
6. **Razorpay webhook HMAC verify** — `X-Razorpay-Signature` checked before any side effect.

---

## Project Structure

```
Eshop/
├── infra/
│   ├── pulumi/                       # Cloudflare, Supabase, Upstash IaC (TS)
│   ├── fly/                          # fly.toml per service
│   └── docker-compose.yml            # Local dev (PG + Redis + RabbitMQ + ES + Kibana + Mailhog)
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
│       ├── Dockerfile
│       └── fly.toml
├── frontend/
│   ├── src/
│   │   ├── pages/{buyer,merchant,admin}/
│   │   ├── components/ui/            # shadcn-generated
│   │   ├── lib/{api,supabase,razorpay}.ts
│   │   └── hooks/
│   └── vite.config.ts
├── .github/workflows/
│   ├── ci.yml                        # Lint + test on PR
│   └── deploy.yml                    # flyctl deploy on main
├── Makefile
└── README.md
```

---

## Build Phases

### Phase 0: Setup (Day 1)
- Provision Supabase project, Upstash Redis, self-hosted Elasticsearch on Fly, CloudAMQP, Cloudflare R2, Resend, Grafana Cloud, Fly.io
- Create Pulumi stack for managed-service config (rotatable secrets, DNS, R2 bucket policy)
- Local `docker-compose up` boots PG/Redis/RabbitMQ/ES/Kibana/Mailhog for offline dev
- Set up shared `pkg/` Go module

### Phase 1: Gateway + Identity
- Gateway with auth middleware verifying Supabase JWT (JWKS)
- Identity profile endpoints
- Rate-limiting middleware
- Audit emit helper wired
- Health/readiness/metrics endpoints
- Deploy to Fly.io, verify `/healthz` from Cloudflare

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
| Compute | Fly.io Hobby | **$5/mo** | All 9 services always-on + 10th ES machine. No cold starts. |
| DB + Auth + RLS + Realtime | Supabase | $0 | 500MB plenty for learning |
| Cache + cart + rate-limit | Upstash Redis | $0 → ~$0.20 | Pay-as-you-go if >10K/day |
| Message broker | CloudAMQP Little Lemur | $0 | 1M msgs/mo, management UI |
| Search | Self-hosted Elasticsearch on Fly | $0 | 10th Fly machine, ~512MB RAM |
| Storage | Cloudflare R2 | $0 | 10GB free, no egress fee |
| Payments | Razorpay | $0 test, 2% live | INR-native |
| Email | Resend | $0 | 3K/mo free |
| Logs/metrics/traces | Grafana Cloud | $0 | 50GB/mo free |
| CDN/DNS/WAF | Cloudflare | $0 | Edge rate-limit primary |
| Frontend | Cloudflare Pages | $0 | |

**Total: $5/mo flat. Predictable. No surprise bills. No cold-start fear. No free-tier whiplash.**

---

## Critical Files (to be created)

- `pkg/audit/emit.go` — every handler calls `audit.Emit(ctx, before, after, action)` — single chokepoint guarantees audit coverage
- `pkg/events/publisher.go` — outbox-aware publisher
- `services/gateway/internal/middleware/ratelimit.go` — Redis sliding window
- `services/order/internal/repository/outbox.go` — transactional outbox
- `services/audit/internal/consumer/handler.go` — `audit.#` binding processor
- `services/catalog/internal/search/sync.go` — ES dual-write with retry
- `infra/pulumi/index.ts` — managed-service IaC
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
4. Buyer adds to cart → checks Redis: `HGETALL cart:{userId}` in Upstash console
5. Buyer checks out → Razorpay test card → webhook → order.created in RabbitMQ Mgmt UI exchanges view
6. Notification consumer fires → check Mailhog (local) or Resend dashboard (prod)
7. **Audit verification**: open Kibana audit dashboard → see every mutation timestamped with actor → confirms "who changed what"
8. Merchant adds tracking → buyer sees → audit logs the change
9. Buyer requests return → merchant approves → refund processed → all 3 events visible in audit feed
10. Admin blocks merchant → audit shows `user.blocked` with admin's user_id as actor
11. **DDoS sim**: `hey -z 30s -c 200 https://api.../products` from one IP → expect 429 after 1000 reqs/min, Cloudflare absorbs rest
12. **Trace verification**: open Grafana Tempo → see single request flow from gateway → order → inventory → RabbitMQ → notification → email

### Visualisations to demonstrate learning
- **RabbitMQ Mgmt UI** (`https://*.cloudamqp.com`): live exchange/queue rates during checkout
- **Kibana** (self-hosted on Fly, `https://kibana.yourdomain.com`): product index inspection + audit search
- **Grafana Cloud**: per-service request rate, error rate, p99 latency
- **Supabase Studio**: SQL editor for RLS testing + Realtime audit feed
- **Upstash Console**: live Redis key inspection for cart + rate-limit counters

---

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| Free tier limits hit on RabbitMQ (1M msgs) | Audit events are high-volume; sample non-critical reads. Upgrade CloudAMQP to $19/month at scale. |
| Supabase 500MB DB filled | Move old audit rows to S3 cold storage after 90 days |
| Razorpay test mode → live | Plan: switch keys after initial KYC; refunds need INR balance |
| Self-hosted ES disk limit | Rotate indices monthly (`products-v1`, `products-v2`); delete old. Monitor disk on Fly machine. |
| RLS bypass on service-role key | Service-role key only in backend env; never in frontend |
