# 55 — Notification Consumer Skeleton

Read AGENTS.md first and follow strictly.

## Feature
Notification service — RabbitMQ consumer with no HTTP API.

## Sub-Feature / Component
Service entry, RabbitMQ consumer setup, Postgres (email logs) + Resend client, health check (broker reachable).

## Pre-requisites
- Completed: 20 (events publisher reference)

## Implementation Steps
1. Scaffold `services/notification/` minus `handler/`. Add `consumer/`, `sender/`, `templates/`.
2. `cmd/main.go`:
   - Init observability.
   - PG pool, RMQ connection (consumer mode).
   - Subscribe to `events` exchange with binding keys: `user.registered`, `user.blocked`, `order.created`, `order.shipped`, `order.delivered`, `return.requested`, `return.approved`, `refund.processed`, `export.ready`.
   - Each binding maps to a queue per event type.
   - Mount only `/healthz`, `/readyz`, `/metrics` on a tiny HTTP server.
3. Deploy: image to GHCR, run on the `workers` box (`10.0.1.17`) via cloud-init. Always-on daemon (persistent AMQP connection, no HTTP port). No `fly.toml`.
4. Graceful shutdown drains in-flight messages before exit.

## Files to Create / Modify
- `services/notification/cmd/main.go`
- `services/notification/Dockerfile`
- `services/notification/go.mod`
- `services/notification/internal/{consumer,sender,templates,repository}/.gitkeep`

## Testing
- **Manual**: boots; consumer connects (visible in RabbitMQ Mgmt UI Connections tab); `/readyz` ok.

## Done When
- [ ] Service boots and connects to RabbitMQ.
- [ ] All queues declared with proper bindings.
- [ ] Connection visible in Mgmt UI.
- [ ] No HTTP API beyond health.
