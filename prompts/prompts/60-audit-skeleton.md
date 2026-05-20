# 60 — Audit Service Skeleton

Read AGENTS.md first and follow strictly.

## Feature
Audit service — centralised "who changed what when" log.

## Sub-Feature / Component
Service entry, Postgres + Elasticsearch + RabbitMQ consumer + minimal HTTP API for admin reads.

## Pre-requisites
- Completed: 05, 55 (consumer pattern)

## Implementation Steps
1. Scaffold `services/audit/`.
2. `cmd/main.go`:
   - PG pool, ES client, RMQ consumer.
   - Subscribe to topic exchange `audit.events` with binding `#` (all keys).
   - Mount HTTP for admin search endpoints + health.
3. `fly.toml` always-on.
4. Add to `go.work`.

## Files to Create / Modify
- `services/audit/cmd/main.go`
- `services/audit/Dockerfile`
- `services/audit/fly.toml`
- `services/audit/go.mod`
- `services/audit/internal/{handler,service,repository,consumer,model}/.gitkeep`
- `services/audit/migrations/.gitkeep`

## Testing
- **Manual**: boots; consumer connection visible in RMQ Mgmt UI.

## Done When
- [ ] Service compiles + boots.
- [ ] `audit.events` exchange + queues declared.
- [ ] Consumer connection persistent.
