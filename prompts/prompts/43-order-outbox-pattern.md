# 43 — Order Transactional Outbox

Read AGENTS.md first and follow strictly.

## Feature
Guaranteed event delivery — events publish to RabbitMQ only after DB commit succeeds, never before.

## Sub-Feature / Component
`orders.outbox` table; goroutine in `cmd/main.go` polls and publishes; ordered delivery per order_id key; retry with exponential backoff.

## Pre-requisites
- Completed: 41

## Implementation Steps
1. Repository helper `repository/outbox.go`:
   - `Enqueue(ctx, tx pgx.Tx, exchange, routingKey, payload []byte, headers)`. Must be called inside the SAME tx as the business write.
2. `worker/outbox_publisher.go`:
   - Loop every 2s.
   - `SELECT id, exchange, routing_key, payload, headers FROM outbox WHERE published_at IS NULL ORDER BY created_at ASC LIMIT 100 FOR UPDATE SKIP LOCKED`.
   - For each, publish to RabbitMQ; on success `UPDATE outbox SET published_at=now() WHERE id=$1`.
   - On failure: increment `attempts`; if `attempts > 10`, move to DLQ table `outbox_dead`; backoff next attempt by `2^attempts` minutes (capped at 1 hr).
3. Add Prom metric `outbox_pending_total`, alert when > 1000.
4. Idempotency on consumer side: include `event_id` (outbox row uuid) in headers; consumers dedupe via Redis set.

## Files to Create / Modify
- `services/order/internal/repository/outbox.go`
- `services/order/internal/worker/outbox_publisher.go`
- `services/order/migrations/002_outbox_extend.{up,down}.sql` (add `attempts`, `next_attempt_at`, `last_error`)

## Testing
- **Unit**: enqueue inside tx fails → row not persisted; outside tx fails by linter.
- **Integration**: stop RabbitMQ → enqueue 5 events → bring up RabbitMQ → all 5 publish within 30s.
- **Manual**: `docker stop rabbitmq` on the msgcache box → enqueue via checkout → `docker start rabbitmq` → events arrive.

## Done When
- [ ] Outbox row + DB write atomic.
- [ ] Publisher polls correctly.
- [ ] Retry with backoff works.
- [ ] DLQ handles poison pills.
- [ ] Prom metric exposed.
