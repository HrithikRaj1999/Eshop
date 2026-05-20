# 62 — Audit RabbitMQ Consumer

Read AGENTS.md first and follow strictly.

## Feature
Consume every audit event and persist to Postgres.

## Sub-Feature / Component
`audit.events` exchange binding `#`; durable queue; idempotent insert by `event_id`; retry + DLQ.

## Pre-requisites
- Completed: 61

## Implementation Steps
1. `consumer/handler.go`:
   - Decode JSON message.
   - Validate required fields (service, entity_type, entity_id, action, occurred_at, event_id).
   - INSERT into `audit.events` with `ON CONFLICT (event_id) DO NOTHING` for idempotency.
   - Ack on success.
2. `pkg/audit/emit.go` (used by producers):
   - Builds event with auto-filled `event_id = uuid`, `trace_id` from ctx, `request_id` from ctx, `ip_address` from request.
   - Publishes to `audit.events` with routing key `audit.{service}.{entity_type}.{action}`.
   - Inside outbox tx whenever called.
3. Compute `diff` server-side: shallow diff of `before_state` vs `after_state` keys.
4. DLQ for malformed messages (3 retries).

## Files to Create / Modify
- `services/audit/internal/consumer/handler.go`
- `services/audit/internal/repository/events.go`
- `pkg/audit/emit.go`
- `pkg/audit/event.go`
- `services/audit/cmd/main.go`

## Testing
- **Unit**: malformed payload → DLQ; duplicate → no double insert.
- **Integration**: emit from identity → row appears in `audit.events` within 5s; same event_id replay → no duplicate.
- **Manual**: trigger user.blocked → audit row visible in Supabase Studio query.

## Done When
- [ ] Consumer drains events.
- [ ] Idempotent insert.
- [ ] DLQ catches bad payloads.
- [ ] `trace_id` propagates from producer span.
