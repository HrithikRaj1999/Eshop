# 71 — Loki Log Shipping

Read AGENTS.md first and follow strictly.

## Feature
Structured JSON logs from every service shipped to Grafana Loki.

## Sub-Feature / Component
Direct HTTP push to Loki from a zerolog hook (preferred), OR a Grafana Agent container per box.

## Pre-requisites
- Completed: 70
- Grafana Cloud Loki endpoint + auth token in env.

## Implementation Steps
1. Option A (Recommended): direct push via zerolog hook.
   - `pkg/obs/loki.go`: writer that batches log lines + pushes to Loki `/loki/api/v1/push` with `service`, `level`, `env` labels.
   - Replace zerolog `Writer` with multi-writer (stdout + Loki).
2. Option B: Grafana Agent container per box — more moving parts.
3. Labels: `service=<name>`, `env=<dev|prod>`, `level=<info|warn|error>`.
4. Keep label cardinality low (no `request_id` as label — keep in body).
5. Buffer + retry on transient failure.

## Files to Create / Modify
- `pkg/obs/loki.go`
- `pkg/obs/logger.go` (wire writer)
- Each service main.go (no change if logger does the work)

## Testing
- **Integration**: trigger error → query Loki `{service="gateway", level="error"}` returns the log.
- **Manual**: Grafana Cloud Logs explorer shows live stream.

## Done When
- [ ] Logs ship within 5s.
- [ ] Labels stable + low-cardinality.
- [ ] Loki push failure does not crash service (retry buffer).
- [ ] Stdout logs still readable via `docker logs <svc>` on the box.
