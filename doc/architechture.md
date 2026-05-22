# Eshop Microservices — Architecture & Design Blueprint

This is the "explain it to me in an interview" guide to Eshop. It walks the requirements, the stack and *why each tool was picked*, the High-Level Design (HLD), the database model, API contracts, the Low-Level Design (LLD), and the key event workflows — with diagrams and a back-of-the-envelope cost breakdown.

---

## 0. The 30-Second Pitch

> Eshop is a **multi-vendor e-commerce platform** (buyers, merchants, admins) built as **9 Go microservices** that talk to each other **asynchronously over RabbitMQ**, not by blocking HTTP calls. It deploys as a **10-box multi-host fleet on Hetzner Cloud — one VPS per service — provisioned by Terraform**, on a private network, fronted by a single **Cloudflare Tunnel** (no public ports). The fleet is **ephemeral**: `make up` to learn, `make down` to destroy. Supabase (Postgres + Auth) and Cloudflare do the heavy lifting on their free tiers. Every state change is **traced (OpenTelemetry)** and **audited (who changed what, when)**.

The whole design optimizes for three things at once: **production-grade patterns** (so it's worth learning), **loose coupling** (so one service failing doesn't take down checkout), and **multi-host operations practice** (Terraform fleet, private networking, per-service deploy) at a **near-zero ephemeral cost** (~$0.06/hr while up; ~$2–3/month if you destroy after each session).

> **Deploy model:** this is a **learning** deployment optimized for *multi-host ops + Terraform mechanics*, not for high availability. One box per service spreads the fleet across 10 hosts (you learn private networking, fleet provisioning, per-service deploy) but it is **not HA** — each service is a single instance, so a box dying takes that one service down. Real HA (replicas + load balancer + clustered state) is a Kubernetes problem, intentionally out of scope here. See [§9](#9-back-of-the-envelope-cost) for the cost-control discipline that keeps this at ~$2–3/mo.

---

## 1. Requirements

### Functional — what it does

Three personas:

1. **Buyers** — browse with fuzzy search, manage a fast cart, checkout via Razorpay (test mode), request returns/refunds.
2. **Merchants** — list/manage products, ship orders, approve/decline returns.
3. **Admins** — block abusive users, inspect a live immutable audit trail.

```mermaid
graph LR
    subgraph Users["System Users"]
        B["Buyer"]
        M["Merchant"]
        A["Admin"]
    end

    subgraph BuyerCases["Buyer Journeys"]
        B --> BC1["Browse Products"]
        B --> BC2["Manage Cart"]
        B --> BC3["Checkout & Pay"]
        B --> BC4["Request Return"]
    end

    subgraph MerchantCases["Merchant Journeys"]
        M --> MC1["List Products"]
        M --> MC2["Manage Shipments"]
        M --> MC3["Approve Refunds"]
    end

    subgraph AdminCases["Admin Journeys"]
        A --> AC1["Block Users"]
        A --> AC2["Inspect Audit Trail"]
    end
```

### Non-Functional — the system qualities (and the interview talking points)

| Quality | How we hit it | Why it matters |
|---|---|---|
| **Low ephemeral cost (~$2–3/mo)** | 10 Hetzner VPS billed hourly, created/destroyed per session via Terraform; everything else on free tiers | No always-on bill; destroy after learning = near-zero cost |
| **Loose coupling / resiliency** | Services never block on each other in the critical path — they publish events to RabbitMQ. Checkout completes even if Notification or Audit is down | One slow/dead service can't cascade into a checkout outage |
| **Polyglot persistence** | Right store per job: Postgres for ACID, Redis for hot ephemeral data, Elasticsearch for fuzzy search + audit analytics | Each workload runs on a store built for it |
| **Guaranteed event delivery** | Transactional **outbox** — the event is written in the *same DB transaction* as the order, then a poller ships it | No "order saved but event lost" if RabbitMQ blips |
| **Observability** | OpenTelemetry traces across HTTP **and** RabbitMQ hops; structured JSON logs shipped to Grafana Cloud (Loki/Tempo/Mimir) | One TraceID follows a request end-to-end, even across async boundaries |

---

## 2. The Stack & Why (the core interview answer)

### Why this shape: ephemeral Hetzner fleet + Terraform + managed free tiers

The design went through two amendments:

1. **(2026-05-21)** Original plan targeted Fly.io + Upstash + Elastic Cloud + CloudAMQP. Dropped because Fly.io bills per-machine (10 always-on VMs ≈ $20–25/mo, not $5) and scale-to-zero breaks our RabbitMQ consumers (no HTTP port to wake them) and adds cold-start risk on the Razorpay webhook.
2. **(2026-05-21, current)** Moved from a *single 4GB VPS running everything* to a **10-box ephemeral multi-host fleet on Hetzner Cloud, provisioned by Terraform** — one VPS per service. Reason: the explicit goal is to **learn multi-host deploy + networking + Terraform mechanics**, which a single box can't teach. To keep it cheap, the fleet is **ephemeral**: Hetzner bills hourly, so `terraform destroy` after each session drops cost to ~$2–3/mo.

Key properties of the current shape:

- **One service per box** → real private-network service-to-service traffic, per-service deploy, fleet provisioning. The multi-host lesson.
- **Cloudflare Tunnel instead of Caddy.** The gateway box runs `cloudflared`, which dials *out* to Cloudflare. No public ingress port on any box; TLS terminates at Cloudflare's edge. Smaller attack surface than an exposed reverse proxy.
- **Ephemeral, not HA.** Single instance per service — this teaches ops, not high availability. A box dying = that service down until reboot/recreate. HA (replicas + LB + clustered state) is deliberately deferred to a future Kubernetes track.
- **Stateful boxes (`msgcache`, `search`) lose data on destroy** — fine: Postgres is external (Supabase, survives), and the ES index rebuilds from Postgres on boot.

### Tool-by-tool: what and *why*

| Layer | Tool | Why this one |
|---|---|---|
| **Compute** | Hetzner Cloud, 10× VPS (mostly `cax11` 4GB ARM; `search` on `cax21` 8GB) | Hourly billing → ephemeral-friendly; free private networking; ~$0.06/hr for the fleet |
| **Provisioning** | Terraform (`hetznercloud/hcloud` provider) | Declarative fleet via `for_each` over a service map; `apply`/`destroy` = clean up/down; the IaC lesson |
| **Ingress / TLS** | Cloudflare Tunnel (`cloudflared` on gateway box) | Outbound tunnel, no open ports; TLS at edge; replaces Caddy |
| **Private networking** | Hetzner private network `10.0.0.0/16` | Service-to-service over static private IPs; nothing on the public internet |
| **Services** | Go 1.22 + chi | Tiny memory footprint (~30–50MB each → comfortable on a 4GB box), fast, great concurrency for consumers/pollers |
| **Primary DB + Auth** | Supabase (Postgres) | Free tier; gives Postgres **+ Auth + RLS + Realtime** in one — RBAC via Row-Level Security out of the box |
| **Cache / cart / rate-limit** | Redis (on `msgcache` box) | Sub-ms reads for carts and sliding-window rate limits; reached over the private network, no command caps |
| **Search** | Elasticsearch 8.x + Kibana (on `search` box) | Fuzzy product search + faceted **audit-log** analytics; Kibana gives a ready-made admin timeline; gets the larger box for 1GB ES heap |
| **Messaging** | RabbitMQ + Mgmt UI (on `msgcache` box) | Topic exchanges for pub/sub; the Management UI lets you *watch* events flow live |
| **Images** | Cloudflare R2 | 10GB free, **zero egress fee** (S3-compatible) |
| **Payments** | Razorpay | INR-native (UPI/netbanking); free in test mode |
| **Email** | Resend (prod) / Mailhog (dev) | React-Email templates; 3K emails/mo free; Mailhog catches mail locally |
| **Observability** | Grafana Cloud (Loki + Tempo + Mimir) | Free 50GB/mo; one place for logs + traces + metrics |
| **Edge** | Cloudflare (DNS + WAF + CDN + rate-limit + Tunnel) | Free L3/L4 DDoS scrubbing + per-IP rate limit *before* traffic reaches the fleet; Tunnel = outbound ingress |
| **Frontend** | React 19 + Vite + TS, Cloudflare Pages | Edge-cached SPA, free hosting |

---

## 3. High-Level Design (HLD)

All public traffic hits **Cloudflare** first (DDoS + per-IP rate limit), then enters the fleet through the **Cloudflare Tunnel** running on the gateway box (`cloudflared` dials out — no public port). The **Gateway** is the single traffic cop that verifies the JWT, applies per-user rate limits, and routes to the other service boxes over the **Hetzner private network** (`10.0.1.x` static IPs). Each box runs exactly one service (or one stateful pair); they bill hourly and are created/destroyed together via Terraform.

```mermaid
graph TB
    subgraph Client["Client Tier (Public)"]
        SPA["React SPA (CF Pages)"]
        CLI["k6 Client (Load Tests)"]
    end

    subgraph Edge["Edge Infrastructure (Cloudflare, Free)"]
        CF["Cloudflare WAF / DNS / per-IP rate-limit"]
        R2["Cloudflare R2 (Images)"]
    end

    subgraph Fleet["Hetzner Fleet — 10 ephemeral VPS, private net 10.0.1.0/24, Terraform-managed"]
        TUN["cloudflared Tunnel"]
        GW["gateway box .10<br/>API Gateway :8000"]

        subgraph AppBoxes["App boxes (one Go service each, private only)"]
            IDP["identity .11 (8081)"]
            CAT["catalog .12 (8082)"]
            CART["cart .13 (8083)"]
            ORD["order .14 (8084)"]
            INV["inventory .15 (8085)"]
            POST["postpurchase .16 (8086)"]
        end

        subgraph WorkerBox["workers box .17 (daemons, no port)"]
            NOTIF["Notification Consumer"]
            AUDIT["Audit Consumer"]
        end

        subgraph MsgBox["msgcache box .18"]
            REDIS[("Redis (6379)")]
            RMQ[("RabbitMQ (5672)")]
        end

        subgraph SearchBox["search box .19 (cax21, 8GB)"]
            ES[("Elasticsearch (9200)")]
            KIB["Kibana (5601)"]
        end
    end

    subgraph Managed["Managed Cloud (Free Tiers)"]
        SUPA[("Supabase Postgres (6543 pooler)")]
        GRAF["Grafana Cloud (Loki/Tempo/Mimir)"]
    end

    SPA --> CF
    CLI --> CF
    CF -->|outbound tunnel| TUN
    TUN --> GW
    KIB -.admin UI via SSH tunnel.-> GW
    RMQ -.admin UI via SSH tunnel.-> GW

    GW --> IDP
    GW --> CAT
    GW --> CART
    GW --> ORD
    GW --> INV
    GW --> POST
    GW --> AUDIT

    IDP --> REDIS
    CART --> REDIS
    GW --> REDIS

    IDP --> RMQ
    CAT --> RMQ
    ORD --> RMQ
    POST --> RMQ
    RMQ --> NOTIF
    RMQ --> AUDIT

    CAT --> ES
    AUDIT --> ES
    ES --> KIB
    CAT --> R2

    IDP --> SUPA
    CAT --> SUPA
    CART --> SUPA
    ORD --> SUPA
    INV --> SUPA
    POST --> SUPA
    AUDIT --> SUPA

    GW -.OTLP.-> GRAF
    IDP -.OTLP.-> GRAF
    CAT -.OTLP.-> GRAF
    CART -.OTLP.-> GRAF
    ORD -.OTLP.-> GRAF
    INV -.OTLP.-> GRAF
    POST -.OTLP.-> GRAF
    NOTIF -.OTLP.-> GRAF
    AUDIT -.OTLP.-> GRAF
```

**One-line per service:**

| Service | Job |
|---|---|
| **Gateway** | Single ingress: JWT verify, RBAC, per-user rate limit, route |
| **Identity** | Extended profile beyond Supabase Auth; admin block/delete |
| **Catalog** | Products + categories; writes index to ES; images to R2 |
| **Cart** | Redis-only fast cart (no SQL) |
| **Order** | Checkout, Razorpay, **transactional outbox**, lifecycle |
| **Inventory** | Stock with `SELECT … FOR UPDATE` to prevent overselling |
| **Post-Purchase** | Returns, replacements, Razorpay refunds |
| **Notification** | RabbitMQ consumer → Resend emails (no HTTP) |
| **Audit** | RabbitMQ consumer → Postgres + ES; admin read endpoints |

---

## 4. Security Model — two access paths (important nuance)

This is a common interview trap, so it's worth being precise.

```mermaid
graph LR
    subgraph FE["Frontend path"]
        SDK["Browser + Supabase SDK<br/>(carries user JWT)"]
    end
    subgraph BE["Backend service path"]
        SVC["Go service<br/>(per-service Postgres role)"]
    end
    DB[("Supabase Postgres")]

    SDK -->|"RLS enforced via auth.uid()"| DB
    SVC -->|"BYPASSRLS + schema-scoped grants"| DB
```

- **Frontend path (anon / authenticated):** the browser talks to Supabase with the user's JWT. **Row-Level Security policies using `auth.uid()` are the security boundary** here — a buyer can only see their own rows.
- **Backend service path:** each Go service connects as its **own restricted Postgres role** (`catalog_service_role`, `order_service_role`, …). These roles have **`BYPASSRLS`** (RLS can't gate them because there's no JWT on a raw connection) **but are scoped to a single schema**. So a compromised Catalog service **cannot touch the `orders` schema**. Authorization on service paths is enforced in the **Gateway RBAC middleware**, not RLS.

> Why not one Supabase `service_role` superkey everywhere? Because it has `BYPASSRLS` over *all* schemas — one leak = total access. Per-service schema-scoped roles give least privilege. **Passwords are set out-of-band (CI secret / `ALTER ROLE`), never committed in migrations.**

Defence in depth: Cloudflare edge (DDoS + per-IP limit) → Cloudflare Tunnel (no public port; TLS at edge) → Gateway (JWT + RBAC + per-user limit) → private network (only the gateway box is internet-reachable) → schema-isolated DB roles → RLS on the frontend path → Razorpay webhook HMAC verify.

---

## 5. Database Design (ERD)

Logical Postgres **schemas**, one per service domain; each service's role can reach only its own schema.

```mermaid
erDiagram
    PROFILE {
        uuid id PK
        string full_name
        string role
        boolean is_blocked
    }
    PRODUCT {
        uuid id PK
        string title
        decimal price
        uuid merchant_id FK
    }
    CART_ITEM {
        uuid user_id PK
        uuid product_id PK
        int quantity
    }
    ORDER {
        uuid id PK
        uuid user_id FK
        string status
        decimal total_amount
    }
    ORDER_ITEM {
        uuid id PK
        uuid order_id FK
        uuid product_id FK
        int quantity
    }
    STOCK {
        uuid product_id PK
        int quantity
    }
    AUDIT_LOG {
        uuid id PK
        string service
        string action
        uuid actor_id FK
        jsonb before_state
        jsonb after_state
    }

    PROFILE ||--o{ PRODUCT : "creates"
    PROFILE ||--o{ ORDER : "places"
    ORDER ||--|{ ORDER_ITEM : "contains"
    PRODUCT ||--o{ ORDER_ITEM : "ordered_in"
    PRODUCT ||--|| STOCK : "has"
```

---

## 6. API Contracts (Gateway Router)

All requests pass through Cloudflare → Cloudflare Tunnel (`cloudflared` on gateway box) → Gateway.

| Endpoint | Method | Role | Description |
|---|---|---|---|
| `/api/auth/register` | POST | Anonymous | Register via Supabase Auth + Identity profile |
| `/api/profile/me` | GET | Authenticated | Current profile metadata |
| `/api/products` | GET | Anonymous | Search/list catalog (queries Elasticsearch) |
| `/api/products` | POST | Merchant | List a new product |
| `/api/cart` | GET | Authenticated | Read cart (queries Redis) |
| `/api/cart` | POST | Authenticated | Add/update items in Redis cart |
| `/api/orders/checkout` | POST | Buyer | Commit cart, return Razorpay order ID |
| `/api/orders/webhook/razorpay` | POST | Webhook | Verify signature, drive outbox |
| `/api/orders/:id/return` | POST | Buyer | Request refund/return |
| `/api/admin/audit` | GET | Admin | Query audit logs (queries Elasticsearch) |

---

## 7. Low-Level Design (LLD)

### Per-service layout

```
services/<service_name>/
├── cmd/
│   └── main.go                 # entry, DI wiring, graceful shutdown
├── internal/
│   ├── handler/                # HTTP handlers (parse JSON, validator/v10)
│   ├── service/                # business logic (coordinates tx + events)
│   ├── repository/             # data access (pgx / redis / amqp / es)
│   ├── model/                  # DTOs + DB structs
│   └── consumer/               # RabbitMQ message handlers (if daemon)
├── migrations/                 # UP/DOWN SQL
└── Dockerfile                  # multi-stage Alpine; added to root docker-compose.yml
```

### Layered flow inside a service

```mermaid
graph TD
    Client["Client Request"] --> Handler["internal/handler<br/>parse + validate (validator/v10)"]
    Handler --> Service["internal/service<br/>business rules + tx coordination"]
    Service --> Repo["internal/repository<br/>pgx SQL + Redis cache-aside"]
    Service --> Pub["events.Publisher<br/>writes to outbox table"]
    Repo --> DB[("Supabase Postgres")]
    Pub --> DB
```

---

## 8. Key Workflows

### 8.1 Checkout + Transactional Outbox

The order row **and** the event are written in the *same DB transaction*. A poller goroutine then ships the event to RabbitMQ — so the event can never be lost even if RabbitMQ is momentarily down.

```mermaid
sequenceDiagram
    autonumber
    actor Buyer as Buyer Frontend
    participant GW as Gateway (8000)
    participant ORD as Order (8084)
    participant INV as Inventory (8085)
    participant SUPA as Supabase PG (6543)
    participant RMQ as RabbitMQ (5672)
    participant NOTIF as Notification Consumer

    Buyer->>GW: POST /api/orders/checkout
    Note over GW: 1. Verify JWT via Supabase JWKS<br/>2. Per-user sliding window in Redis: INCR rl:user:ID:min<br/>3. OK if &lt; 100 req/min

    GW->>ORD: Forward POST /orders/checkout

    ORD->>INV: POST /inventory/reserve
    Note over INV: BEGIN;<br/>SELECT qty FROM inventory.stock WHERE product_id='prod_99' FOR UPDATE;<br/>INSERT inventory.stock_reservations;<br/>COMMIT;
    INV-->>ORD: 200 OK (reserved)

    Note over ORD: BEGIN tx (order_service_role)
    ORD->>SUPA: INSERT INTO orders.orders
    ORD->>SUPA: INSERT INTO orders.outbox
    Note over ORD: COMMIT (atomic order + outbox)

    ORD-->>Buyer: Razorpay Order ID + payment params
    Note over Buyer: Pay on frontend via Razorpay SDK

    Note over ORD: Outbox poller goroutine
    ORD->>SUPA: SELECT * FROM orders.outbox FOR UPDATE SKIP LOCKED
    ORD->>RMQ: AMQP publish to exchange 'events'
    ORD->>SUPA: UPDATE orders.outbox SET status='sent'

    RMQ->>INV: order.created → inventory-deduct queue
    Note over INV: BEGIN;<br/>DELETE stock_reservations;<br/>UPDATE stock SET qty = qty - 2;<br/>COMMIT;
    RMQ->>NOTIF: order.created → notification-email queue
    Note over NOTIF: Render React-Email template, call Resend
```

### 8.2 Distributed Tracing + Audit shipping

A single `TraceID` follows the request across HTTP **and** the RabbitMQ hop (traceparent travels in AMQP headers), so the whole flow is one waterfall in Grafana Tempo.

```mermaid
sequenceDiagram
    autonumber
    actor Admin as Admin Frontend
    participant GW as Gateway (8000)
    participant IDP as Identity (8081)
    participant SUPA as Supabase PG (6543)
    participant RMQ as RabbitMQ (5672)
    participant AUDIT as Audit (daemon)
    participant ES as Elasticsearch (9200)
    participant GRAF as Grafana Cloud

    Admin->>GW: PUT /api/admin/users/usr_456/block
    Note over GW: OTel trace context: TraceID=tr_000abc123, SpanID=sp_00001

    GW->>IDP: Forward with traceparent header
    Note over IDP: Extract context, child span sp_00002

    IDP->>SUPA: UPDATE identity.profiles SET is_blocked=true
    Note over IDP: audit.Emit(ctx, event) builds payload

    IDP->>RMQ: AMQP publish to 'audit.events'
    Note over RMQ: Key audit.identity.profile.blocked<br/>traceparent in AMQP headers

    IDP-->>GW: 200 OK
    GW-->>Admin: 200 OK

    RMQ->>AUDIT: deliver to audit-events-queue
    Note over AUDIT: Extract traceparent, consumer span sp_00003
    AUDIT->>SUPA: INSERT INTO audit.logs
    AUDIT->>ES: POST /audit-v1/_doc

    Note over GW,AUDIT: All services log zerolog JSON with trace_id
    Note over GRAF: Grafana Agent scrapes JSON logs → Loki
    Admin->>GRAF: Query TraceID tr_000abc123
    GRAF-->>Admin: Unified OTel waterfall + correlated Loki logs
```

---

## 9. Back-of-the-Envelope Cost

### The model: ephemeral, billed by the hour

Hetzner bills **hourly while a box exists** (a powered-off box still bills — only `terraform destroy` stops the meter). Cost is therefore *hours running × fleet rate*, not a flat monthly figure. The whole stack lives in [`infra/terraform/`](../infra/terraform/): `make up` to start, `make down` to destroy.

### Fleet hourly rate (everything up)

| Box(es) | Type | $/hr |
|---|---|---|
| gateway + 6 app + workers + msgcache (9× 4GB ARM) | `cax11` | ~$0.005 ea → ~$0.045 |
| search (8GB ARM, for ES heap) | `cax21` | ~$0.013 |
| Public IPv4 (gateway only) | — | ~$0.0007 |
| **Fleet total** | | **~$0.06/hr** |

| Layer | Service | Cost | Note |
|---|---|---|---|
| Compute | Hetzner 10× VPS | **~$0.06/hr** | Ephemeral; destroy after each session |
| DB + Auth + RLS + Realtime | Supabase | $0 | 500MB free tier; external, survives destroy |
| Cache / messaging / search | Redis · RabbitMQ · ES+Kibana | $0 | Run on fleet boxes (msgcache + search) |
| Images | Cloudflare R2 | $0 | 10GB free, zero egress |
| Payments / Email | Razorpay · Resend | $0 test / free tier | |
| Logs/metrics/traces | Grafana Cloud | $0 | 50GB/mo free |
| Edge + Tunnel + Frontend | Cloudflare + Pages | $0 | DDoS, WAF, CDN, Tunnel, static hosting |

### What you actually pay (learn → destroy)

| Pattern | Cost |
|---|---|
| One 4-hour learning session | **~$0.25** |
| ~10 sessions / month | **~$2.50** |
| ⚠️ Left running 24/7 (forgot `make down`) | **~$40/mo** |

**Cost control = the `destroy` habit, not the architecture.** Set a Hetzner spend alert as a backstop. End every session with `make down` and confirm zero servers in the console.

### Does each box fit its RAM?

Per-box, not per-fleet — that's the point of splitting. Each Go service ~30–50MB on a 4GB box (99% headroom). The only tight box is **search**: ES (1GB heap, ~1.5–2GB RSS) + Kibana (~0.5GB) → that box is `cax21` (8GB) so it's comfortable. RabbitMQ + Redis share the 4GB `msgcache` box easily.

### Rough capacity

- Each service has a whole box to itself → no noisy-neighbour contention; handles the learning/demo load (k6 target: 100 RPS sustained for 5 min through the Gateway).
- Supabase free 500MB caps total rows → mitigation: move audit rows older than 90 days to cold storage.
- Cloudflare absorbs volumetric abuse at the edge (per-IP 1000/min) before it ever reaches the fleet.
- **Not HA:** one instance per service. A box dying drops that service until recreated. HA = replicas + LB + clustered state = a Kubernetes track, out of scope here.

---

## 10. Production Patterns Covered (the "why this is worth building" list)

API Gateway (auth + rate-limit) · RBAC via Postgres RLS · event-driven pub/sub (RabbitMQ topic exchanges) · **transactional outbox** (guaranteed delivery) · **idempotency keys** (Razorpay webhook dedup) · **atomic reservations** (`SELECT FOR UPDATE`, no overselling) · distributed tracing (OTel across HTTP + AMQP) · structured JSON logging · health/readiness probes · graceful shutdown · circuit breaker on inter-service calls · async job queue (order exports) · **audit log / CDC** · search indexing pipeline (Catalog → ES with retry) · cache-aside (Redis) · multi-layer DDoS defence.
