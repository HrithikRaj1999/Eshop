# Eshop — Step-by-Step Build Runbook

How a real team builds this: **a walking skeleton first, then one feature slice
at a time (frontend + backend together), then production patterns layered in as
depth passes.** Deploy is dead last.

> Read [`../../AGENTS.md`](../../AGENTS.md) before each session (locked stack +
> conventions). Architecture: [`../architechture.md`](../architechture.md).
> Per-feature how-to: [`../../prompts/`](../../prompts/). This runbook is the
> *order, slices, and gates*; the prompts are the *detailed how*.

## Why this shape (and not "build each service fully")

A junior team needs a **tight feedback loop**: build one thin feature end-to-end,
see it on screen, ship it, repeat. So:

- **Feature slices, not service silos.** Each slice cuts through frontend + Go
  backend (handler → service → repository → DB) for *one* capability. You see a
  working screen at the end of every slice.
- **Walking skeleton before patterns.** Get product-list working ugly-but-real
  (one service, Postgres, one React page, no auth/events/search) before adding
  any production machinery.
- **Production patterns are depth passes.** Auth/RLS, RabbitMQ + outbox, search,
  payments, audit, observability are layered onto a *working* app — not
  front-loaded onto a beginner.
- **Microservices arrive as needed.** Repo is 9 services by design, but only one
  exists at first. New services appear when a slice needs them. Gateway + JWT
  routing show up at the auth depth pass, not day 1.

## Team roles (1 backend, 1 frontend, 1 devops)

| Role | Owns | Busy from |
|---|---|---|
| **Backend** | Go services: handler/service/repository (MVC), migrations, events | Stage 1 |
| **Frontend** | React SPA: pages, components, API client, state | Stage 1 (in parallel) |
| **DevOps** | local compose, CI, image builds, Terraform fleet | Stage 0, then CI mid-way, fleet last |

Frontend + backend work the **same slice** in parallel against an agreed API
contract. Nobody waits weeks.

## The Go service shape (MVC, every service the same)

```
services/<svc>/
├── cmd/main.go                  # wire deps, mount router, start
└── internal/
    ├── handler/                 # HTTP: parse + validate + write response   (Controller)
    ├── service/                 # business rules                            (logic)
    ├── repository/              # pgx / redis / es / amqp                   (Model/data)
    └── model/                   # DTOs + domain structs                     (View = JSON)
```
"MVC in Go" here = **handler (controller) → service → repository (model)**, JSON
as the view. Build a feature through these 4 layers, one endpoint at a time.

## Stage map

| Stage | Title | What you get | Patterns added |
|---|---|---|---|
| [0](stage-0-setup.md) | Setup & local infra | tools, accounts, `make dev` boots Postgres/Redis/etc | — |
| [1](stage-1-walking-skeleton.md) | Walking skeleton | **product list + create** on screen, end-to-end | Go MVC, pgx, React page |
| [2](stage-2-feature-slices.md) | Core feature slices | product detail, cart, basic checkout (no pay) | more slices, Redis cart |
| [3](stage-3-auth.md) | Depth: Auth + Gateway | login, roles, RLS; gateway routing appears | Supabase JWT, RLS, gateway |
| [4](stage-4-events.md) | Depth: Events + Outbox | order events, async flow | RabbitMQ, transactional outbox |
| [5](stage-5-search.md) | Depth: Search | fuzzy product search | Elasticsearch dual-write |
| [6](stage-6-payments.md) | Depth: Payments | real Razorpay checkout | webhook HMAC, idempotency |
| [7](stage-7-returns-notification.md) | Depth: Returns + Email | returns/refunds, emails | consumer, refund API, DLQ |
| [8](stage-8-audit-observability.md) | Depth: Audit + Observability | who-changed-what, traces | audit consumer, OTel, Loki/Tempo |
| [9](stage-9-dockerize-deploy.md) | Dockerize → Harden → Deploy | live on Hetzner fleet | images, k6/chaos, Terraform |

## How to work a slice

1. Agree the **API contract** (endpoint, request, response JSON) — FE + BE both code to it.
2. Backend: build the vertical (route → model → repo → service → handler → test).
3. Frontend: build the page against the contract (mock until BE ready).
4. Wire together, run locally, verify the screen.
5. Commit per slice: `feat(<svc>): <subject>` + `Implements prompt <NN>`.
6. Pass the **Exit gate** before the next slice.

## Two rules that prevent rework
- **Ugly-first, then refactor.** Make the slice work plainly; add the pattern in
  its depth pass. Don't gold-plate early.
- **Contract-first.** FE and BE never block each other if the JSON contract is
  agreed up front.
