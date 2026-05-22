# Stage 7 — Depth Pass: Returns + Notification

**Goal:** post-purchase flows (returns, refunds) and the first event consumer
turning events into emails. Builds on Stage 4 events + Stage 6 payments.

**Roles:** Backend (postpurchase + notification consumer). Frontend (returns UI).

---

## 7.1 Post-Purchase service — prompts [50](../../prompts/prompts/50-postpurchase-skeleton.md)–[54](../../prompts/prompts/54-postpurchase-replacements.md)
- New `postpurchase` service; `postpurchase` schema + RLS.
- Returns: initiate (within window) → merchant approve → `return.approved`.
- Refund: Razorpay refund API → `refund.processed`.
- Replacements flow.

## 7.2 Notification consumer (new service, no HTTP) — prompts [55](../../prompts/prompts/55-notification-skeleton.md)–[58](../../prompts/prompts/58-notification-dlq.md)
- Subscribes to `events` (binding keys: order.*, return.*, refund.*, user.*).
- React-Email templates → Resend (prod) / **Mailhog (dev)**.
- `email_logs` table; **DLQ + retry** (3 attempts → `events.notification.dlq`).
- Runs on the `workers` box in prod.

## 7.3 Frontend — prompts [88](../../prompts/prompts/88-buyer-orders.md), [89](../../prompts/prompts/89-buyer-returns.md), [94](../../prompts/prompts/94-merchant-returns.md)
- Buyer: order history, request return. Merchant: approve/refund.

## Local verify
```bash
# buyer requests return → merchant approves → refund.processed
# notification consumes order.created/return.approved → email in Mailhog (:8025)
# force send failure → retries → DLQ after 3
```

## Exit gate
- [ ] Return → approve → refund works (events via outbox).
- [ ] Emails land in Mailhog; failures hit DLQ (no silent loss).
- [ ] Consumer visible in RabbitMQ Mgmt UI.
- [ ] Lint + tests green.
