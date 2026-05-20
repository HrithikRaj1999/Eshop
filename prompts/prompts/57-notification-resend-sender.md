# 57 — Resend Email Sender + Logs

Read AGENTS.md first and follow strictly.

## Feature
Send rendered HTML emails via Resend API; log every attempt in Postgres.

## Sub-Feature / Component
`sender/resend.go` HTTP client; `consumer/` dispatcher per event type; `email_logs` table.

## Pre-requisites
- Completed: 56
- `RESEND_API_KEY` env set; sender domain verified.

## Implementation Steps
1. Migration `001_notifications.up.sql`:
   ```sql
   create schema if not exists notifications;
   create table notifications.email_logs (
     id uuid primary key default gen_random_uuid(),
     recipient text not null,
     template text not null,
     subject text,
     status text not null check (status in ('queued','sent','failed','bounced')),
     resend_message_id text,
     error text,
     event_id text,
     created_at timestamptz not null default now(),
     sent_at timestamptz
   );
   create index on notifications.email_logs(recipient);
   create index on notifications.email_logs(status);
   ```
2. `sender/resend.go`:
   - `Send(ctx, to, subject, html, text, tags) (messageID, error)` via Resend REST API.
3. `consumer/dispatcher.go`:
   - Maps routing key → template name + subject builder.
   - Fetches recipient + props (e.g., for `order.created` joins from order DB read replica or calls Identity for email).
   - Renders → sends → logs.
4. Dedupe by `event_id` header (from outbox); skip if log row exists with same `event_id`.

## Files to Create / Modify
- `services/notification/migrations/001_notifications.{up,down}.sql`
- `services/notification/internal/sender/resend.go`
- `services/notification/internal/consumer/dispatcher.go`
- `services/notification/internal/repository/email_log.go`

## Testing
- **Integration**: publish test event to RabbitMQ → email sent to Mailhog → log row inserted.
- **Manual**: Resend dashboard shows sent message in test mode.

## Done When
- [ ] Every event triggers correct template.
- [ ] Logs include status + message_id.
- [ ] Duplicate event = no duplicate email (idempotent).
- [ ] OTel span per send.
