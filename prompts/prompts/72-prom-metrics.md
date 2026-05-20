# 72 — Prometheus RED Metrics

Read AGENTS.md first and follow strictly.

## Feature
Standard Rate / Error / Duration metrics per HTTP handler + queue consumer + DB pool.

## Sub-Feature / Component
`/metrics` endpoint per service scraped by Grafana Cloud Mimir; standard label set.

## Pre-requisites
- Completed: 70

## Implementation Steps
1. `pkg/obs/metrics.go`:
   - `http_request_duration_seconds` histogram (method, path, status, service).
   - `http_requests_total` counter (same labels).
   - `db_query_duration_seconds` histogram (operation, service).
   - `rmq_messages_processed_total` counter (queue, status).
   - `rmq_messages_processing_duration_seconds` histogram.
   - `outbox_pending_total` gauge.
   - `audit_events_ingested_total` counter (in audit service).
2. Hook into chi via `pkg/chi.Metrics` middleware.
3. Hook DB via pgxpool stats poller (every 10s).
4. Each service exposes `/metrics`.
5. Configure Grafana Cloud "Hosted Prometheus" remote_write OR use prom-agent sidecar.

## Files to Create / Modify
- `pkg/obs/metrics.go`
- `pkg/chi/middleware.go`
- Each service `cmd/main.go` (mount `/metrics`)

## Testing
- **Manual**: `curl /metrics` returns Prom text format; Grafana shows queries.

## Done When
- [ ] All services expose `/metrics`.
- [ ] Histograms have appropriate buckets.
- [ ] No high-cardinality labels (no user_id, request_id labels).
- [ ] Metrics visible in Grafana Cloud.
