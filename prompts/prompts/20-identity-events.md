# 20 — Identity Event Publishing

Read AGENTS.md first and follow strictly.

## Feature
Identity service emits business events to RabbitMQ for downstream consumers.

## Sub-Feature / Component
RabbitMQ topic exchange declaration, transactional outbox for guaranteed delivery, event publisher in shared `pkg/events`.

## Pre-requisites
- Completed: 19

## Implementation Steps
1. `pkg/events/publisher.go`:
   - `RabbitPublisher` struct holding `*amqp091.Connection`, channel pool.
   - `Publish(ctx, exchange, routingKey, payload []byte, headers map)` — declares topic exchange idempotently, publishes with `Mandatory=true`, `DeliveryMode=persistent`.
   - Returns error if broker unreachable.
2. Outbox pattern setup in identity:
   - Migration `002_outbox.up.sql` — `public.identity_outbox(id uuid, exchange text, routing_key text, payload jsonb, headers jsonb, created_at, published_at nullable)`.
   - Repository writes outbox row in same transaction as profile mutation.
   - Background goroutine in `cmd/main.go` polls `published_at IS NULL` rows every 2s, publishes, marks sent.
3. Event payloads:
   - `user.registered` → `{user_id, email, full_name, role, registered_at}` (published by Supabase trigger via Postgres webhook → identity HTTP endpoint, OR identity polls `auth.users` for new rows; choose webhook approach using Supabase Database Webhooks).
   - `user.blocked` → `{user_id, blocked_by, reason, blocked_at}`.
   - `user.deleted` → `{user_id, deleted_by, deleted_at}`.

## Files to Create / Modify
- `pkg/events/publisher.go`
- `pkg/events/types.go` (event constants + payload structs)
- `services/identity/migrations/002_outbox.{up,down}.sql`
- `services/identity/internal/repository/outbox.go`
- `services/identity/internal/worker/outbox_publisher.go`
- `services/identity/cmd/main.go` (start worker)

## Testing
- **Unit**: outbox writer atomic with profile update; publisher retries on transient error.
- **Integration**: block user → outbox row appears → within 5s, message visible in RabbitMQ Mgmt UI → `published_at` set.
- **Manual**: kill RabbitMQ mid-flow → restart → outbox replays pending rows.

## Done When
- [ ] Topic exchange `events` declared.
- [ ] Outbox table created.
- [ ] Publisher worker runs.
- [ ] Message visible in RabbitMQ Mgmt UI on user.blocked.
- [ ] Broker restart does not lose events.
