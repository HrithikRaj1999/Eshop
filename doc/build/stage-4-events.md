# Stage 4 — Depth Pass: Events + Transactional Outbox

**Goal:** make the app event-driven. Introduce RabbitMQ, the transactional
outbox, and inventory reservation — the core distributed-systems lesson. Applied
to the working checkout from Stage 2.

**Roles:** Backend leads. Frontend mostly idle (small status UI). DevOps ensures
RabbitMQ healthy + Mgmt UI.

---

## 4.1 Shared events pkg — prompt [02](../../prompts/prompts/02-shared-pkg-skeleton.md) (events part)
- `pkg/events`: RabbitMQ publisher (**outbox-aware**) + consumer base (retry + DLQ) + event types.
- Topic exchange `events`.

## 4.2 Inventory service + reservation — prompts [33](../../prompts/prompts/33-inventory-skeleton.md)–[37](../../prompts/prompts/37-inventory-deduct-confirm.md)
- New `inventory` service; `stock` + `stock_reservations`.
- **Atomic reserve:** `BEGIN; SELECT qty ... FOR UPDATE; INSERT reservation; COMMIT;` — no oversell. Write the parallel-reserve test.

## 4.3 Order outbox — prompts [41](../../prompts/prompts/41-order-schema.md), [43](../../prompts/prompts/43-order-outbox-pattern.md)
- Add `outbox` table to `orders` schema.
- Checkout now: reserve inventory → write order **+ outbox row in one tx** → poller goroutine publishes `order.created` to RabbitMQ + marks sent.
- **Never publish to RabbitMQ inside the tx** — write outbox, let poller ship.

## 4.4 First real consumer
- Inventory consumes `order.created` → deduct stock (or release on timeout).
- Watch the flow live in RabbitMQ Mgmt UI (`:15672`).

## Local verify
```bash
# checkout → order + outbox committed atomically → poller publishes
# RabbitMQ Mgmt UI: order.created delivered to inventory-deduct queue
# stop rabbitmq mid-checkout → order still saved; restart → outbox drains (Stage 9 chaos proves it)
# parallel reserve 1 unit → exactly one wins
```

## Exit gate
- [ ] `order.created` flows order → RabbitMQ → inventory via outbox poller.
- [ ] Order + outbox commit atomically (one tx); no direct publish in tx.
- [ ] Concurrent reservation never oversells (test proves it).
- [ ] RabbitMQ down → order persists, event delivered after recovery.
- [ ] Lint + tests green.

## Senior-dev note
The outbox is the highest-value pattern in the whole build. Spend time here.
The lesson: DB commit and message publish can't be atomic across two systems —
so make the event part of the DB tx, then ship asynchronously.
