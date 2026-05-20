# 44 — Razorpay Webhook Handler

Read AGENTS.md first and follow strictly.

## Feature
Razorpay sends payment captured/failed webhooks; handler verifies signature and triggers post-payment flow via transactional outbox SAGA.

## Architecture: Outbox SAGA (not direct calls)
**Critical design rule**: the webhook handler MUST NOT directly call Inventory/Cart services. Doing so risks silent stock divergence if either call fails after the order is marked paid.

Instead:
1. Webhook handler verifies HMAC → writes `payment.captured` to `orders.outbox` table **in the same Postgres transaction** as updating `orders.status = 'paid'`.
2. A dedicated **outbox worker goroutine** polls the outbox table, and for each `payment.captured` event:
   - Calls Inventory `POST /deduct` (exponential backoff: 1s, 2s, 4s — 3 retries total).
   - Calls Cart `DELETE /cart` (same backoff).
   - On success: marks outbox row as `sent`, publishes `order.created` to RabbitMQ.
   - On exhaustion: moves to DLQ (`orders.outbox_dlq` table) for manual review.
3. This guarantees: if the tx commits, Inventory and Cart WILL eventually be called — even if they're temporarily down. No silent stock divergence.

### Step idempotency (prevents double-deduct on retry)
**Critical**: the worker retries the *whole row*, so a row where deduct succeeded but cart-clear failed would re-run deduct → double-decrement stock. Two defences, both required:
- **Sub-step tracking**: add `deducted_at` and `cart_cleared_at` columns to the outbox row. Worker skips any sub-step already stamped. Stamp each sub-step in its own committed update immediately after the call returns 2xx.
- **Idempotent deduct endpoint** (already built in prompt 37): Inventory `POST /deduct` is keyed by `order_id` via Redis set `inventory:processed:{orderId}` — deducting an already-deducted order is a 200 no-op. Belt-and-suspenders against a worker crash between the deduct call and the `deducted_at` stamp.

## Sub-Feature / Component
`POST /orders/webhook/razorpay` with HMAC-SHA256 signature verify, idempotency dedupe, payment status update via outbox, outbox worker with exponential backoff + DLQ.

## Pre-requisites
- Completed: 42, 43 (outbox table + publisher already in place)
- `RAZORPAY_WEBHOOK_SECRET` env set.

## Implementation Steps

### A. Webhook Handler
1. `handler/webhook.go`:
   - Read raw body before parsing.
   - Compute `hmac.New(sha256.New, []byte(secret))`; compare against `X-Razorpay-Signature` header.
   - On mismatch: 400, log warning with request_id.
   - Parse event.
2. Idempotency: check Redis set `razorpay:processed:{payment_id}`; if present, return 200 (no-op).
3. `service/payment.go`:
   - For `payment.captured`:
     - Begin tx.
     - Update `orders.status = 'paid'`, `paid_at = now()`.
     - Insert/update `payments` row.
     - **Write to outbox**: `INSERT INTO orders.outbox (event_type, payload, created_at) VALUES ('payment.captured', <json with order_id, payment_id, amount, items>, now())`. Same tx as the order update.
     - Commit.
     - Add to Redis processed set with 7-day TTL.
   - For `payment.failed`:
     - Update payment status = 'failed'.
     - Write to outbox: `payment.failed` event.
     - Call Inventory `POST /release` (this can be direct — releasing is safe; if it fails, reservation expires on its own via TTL).
     - Add to Redis processed set.
4. Audit emit on each branch.

### B. Outbox Worker (SAGA)
5. `internal/worker/payment_saga.go`:
   - Poll `orders.outbox` every 1 second for `event_type = 'payment.captured'` rows where `sent = false`.
   - For each row:
     a. If `deducted_at` is null: call Inventory `POST /deduct` (idempotent, keyed by `order_id`) with items from payload. On 2xx, stamp `deducted_at = now()` in its own commit. If fails:
        - Exponential backoff: 1s → 2s → 4s (3 retries total).
        - On final failure: move row to `orders.outbox_dlq`, log error, fire alert metric. Do NOT proceed to cart clear.
     b. If `cart_cleared_at` is null: call Cart `DELETE /cart` for the buyer. On 2xx, stamp `cart_cleared_at = now()`. Same backoff + DLQ pattern.
     c. Once both sub-steps stamped: mark outbox row `sent = true`, publish `order.created` via RabbitMQ publisher (from prompt 43).
   - Worker runs as a goroutine started in `cmd/main.go`.

### C. DLQ + sub-step Schema (add to migration)
6. `orders.outbox`: add nullable `deducted_at timestamptz`, `cart_cleared_at timestamptz` columns.
7. `orders.outbox_dlq` table: same columns as `orders.outbox` + `failed_at`, `error_message`, `retry_count`.

(Inventory `/deduct` idempotency reuses the Redis `inventory:processed:{orderId}` set from prompt 37 — no new table needed.)

## Files to Create / Modify
- `services/order/internal/handler/webhook.go`
- `services/order/internal/service/payment.go`
- `services/order/internal/worker/payment_saga.go` (NEW — SAGA worker)
- `services/order/cmd/main.go` (route + start saga worker)
- `services/order/migrations/<NNN>_outbox_dlq.up.sql` (NEW)

## Testing
- **Unit**: signature mismatch → 400; valid signature different events → expected branch.
- **Outbox**: `payment.captured` webhook → outbox row written in same tx → worker picks up → calls Inventory deduct + Cart clear.
- **DLQ**: kill Inventory service → worker retries with backoff → exhausts retries → row moves to DLQ → restore Inventory → manually replay DLQ row → success.
- **Integration**: replay same webhook twice → second is no-op (idempotent); failed payment releases reservation.
- **Manual**: Razorpay dashboard → test mode → trigger webhook to ngrok tunnel → verify order paid + outbox row consumed + `order.created` published + email sent (after notification service done).

## Done When
- [ ] Signature verified, never bypassed.
- [ ] Idempotent under replay.
- [ ] `payment.captured` written to outbox in same tx as order status update (one atomic unit).
- [ ] Outbox SAGA worker drives Inventory deduct + Cart clear with exponential backoff.
- [ ] Sub-steps stamped (`deducted_at`/`cart_cleared_at`); retry never double-deducts.
- [ ] Inventory `/deduct` idempotent by `order_id` (Redis set from prompt 37).
- [ ] DLQ captures exhausted retries; no silent failures.
- [ ] `order.created` published exactly once (after saga completes, not at webhook time).
- [ ] Failed payment releases reservation cleanly.
- [ ] Webhook URL public + rate-limited by Cloudflare.
