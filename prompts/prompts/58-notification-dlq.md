# 58 — Notification DLQ + Retry

Read AGENTS.md first and follow strictly.

## Feature
Failed sends retry with backoff; permanent failures park in DLQ for inspection.

## Sub-Feature / Component
RabbitMQ DLX (dead-letter exchange) configuration; retry queue with TTL; DLQ admin endpoint to re-drive.

## Pre-requisites
- Completed: 57

## Implementation Steps
1. Declare queues with arguments:
   - `events.notification.<event>` → main queue, `x-dead-letter-exchange: events.notification.dlx`.
   - `events.notification.retry.<event>` → retry queue, `x-message-ttl: 30000`, dead-letter back to main.
   - `events.notification.dlq` → permanent parking.
2. Consumer logic on send failure:
   - Increment header `x-retry-count`.
   - If count < 3 → ack, republish to retry queue with TTL.
   - If count ≥ 3 → reject without requeue → routes to DLQ via DLX.
3. Admin endpoint (admin role, behind gateway): `GET /admin/notifications/dlq` lists DLQ depth; `POST /admin/notifications/dlq/redrive` moves N messages back to main queue.
4. Prom metric `notification_dlq_depth`.

## Files to Create / Modify
- `services/notification/internal/consumer/dlq.go`
- `services/notification/internal/handler/admin.go` (small HTTP API for DLQ ops)
- `services/notification/cmd/main.go`

## Testing
- **Unit**: retry count increment + DLQ promotion logic.
- **Integration**: simulate Resend 500 → 3 retries → DLQ; redrive moves back.
- **Manual**: RabbitMQ Mgmt UI shows queues with messages; observe TTL behaviour.

## Done When
- [ ] Failed sends retry 3 times.
- [ ] After 3 fails, message in DLQ.
- [ ] Admin can re-drive.
- [ ] DLQ depth exposed as metric.
