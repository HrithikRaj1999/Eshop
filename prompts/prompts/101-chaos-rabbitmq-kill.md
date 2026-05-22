# 101 — Chaos: Kill RabbitMQ Mid-Checkout

Read AGENTS.md first and follow strictly.

## Feature
Verify outbox pattern survives broker outage.

## Sub-Feature / Component
Toxic test: place an order, kill RabbitMQ, observe outbox accumulates, restart broker, observe drain.

## Pre-requisites
- Completed: 43, 100

## Implementation Steps
1. Script `tests/chaos/rmq-kill.sh`:
   - Start checkout flow (script signs in, adds items, posts checkout).
   - Mid-flow: `ssh -J root@<gateway-ip> root@10.0.1.18 'docker stop rabbitmq'` (or `docker stop rabbitmq` for local).
   - Observe Order Service logs continue without crash.
   - Observe `outbox` table grows.
   - Wait 30s.
   - `ssh -J root@<gateway-ip> root@10.0.1.18 'docker start rabbitmq'` → broker resumes.
   - Observe outbox publisher drains all rows within 60s.
   - Observe Notification + Audit catch up.
2. Asserts via SQL: `SELECT count(*) FROM outbox WHERE published_at IS NULL` → 0 after 90s.

## Files to Create / Modify
- `tests/chaos/rmq-kill.sh`
- `tests/chaos/README.md`

## Testing
- **Manual**: run script in staging.

## Done When
- [ ] No order data lost.
- [ ] No customer-facing failure during outage.
- [ ] Outbox drains fully after recovery.
- [ ] Events arrive in order.
- [ ] No duplicate notifications (idempotency intact).
