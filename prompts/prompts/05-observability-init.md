# 05 — Observability Init

Read AGENTS.md first and follow strictly.

## Feature
Observability primitives in `pkg/obs/` ready for every service to import.

## Sub-Feature / Component
zerolog config wired to stdout JSON + Loki shipper hook; OTel SDK initialiser with OTLP HTTP exporter; Prometheus registry with standard RED histograms.

## Pre-requisites
- Completed: 02, 03

## Implementation Steps
1. `pkg/obs/logger.go`:
   - `Init(svcName string)` → configures global zerolog: timestamp, level, service field.
   - `Logger(ctx context.Context) *zerolog.Logger` → returns logger with trace_id + request_id from context.
   - Helpers `WithRequest(ctx, requestID)`, `WithUser(ctx, userID)`.
2. `pkg/obs/tracer.go`:
   - `Init(ctx, svcName, otlpEndpoint string) (shutdown func(), err)` → OTLP HTTP exporter, batch span processor, resource attrs (service.name, service.version).
   - Use W3C TraceContext propagator.
3. `pkg/obs/metrics.go`:
   - Default Prom registry with standard collectors.
   - Histogram `http_request_duration_seconds` labelled by method, path, status.
   - Counter `http_requests_total` labelled by method, path, status.
4. `pkg/chi/middleware.go`:
   - `RequestID`, `Logger`, `Tracer`, `Recover`, `CORS`, `Metrics` (records RED into Prom).
5. Write tests asserting log JSON shape and trace propagation.

## Files to Create / Modify
- `pkg/obs/logger.go`
- `pkg/obs/tracer.go`
- `pkg/obs/metrics.go`
- `pkg/chi/middleware.go`
- `pkg/obs/*_test.go`

## Testing
- **Unit**:
  - Log line contains `service`, `level`, `time`, `trace_id` when ctx has trace.
  - Tracer init returns non-nil shutdown.
  - Metrics middleware increments counter on test request.
- **Integration**:
  - Spin up Jaeger from compose, send 1 span, verify visible in Jaeger UI.

## Done When
- [ ] Tests pass.
- [ ] Jaeger UI shows test span.
- [ ] Logger emits JSON with required fields.
- [ ] No `fmt.Println` in committed code.
