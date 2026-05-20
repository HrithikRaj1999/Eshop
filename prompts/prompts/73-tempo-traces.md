# 73 — Tempo Traces End-to-End

Read AGENTS.md first and follow strictly.

## Feature
Production traces shipped to Grafana Tempo; end-to-end visualisation of a checkout request.

## Sub-Feature / Component
OTLP exporter pointed at Grafana Tempo; sampling policy; span naming conventions.

## Pre-requisites
- Completed: 70

## Implementation Steps
1. `pkg/obs/tracer.go`: switch OTLP endpoint to Tempo URL in prod env.
2. Sampling:
   - `ParentBased(TraceIDRatioBased(0.1))` in prod (10% baseline).
   - `AlwaysOn` in dev.
   - Override for errors: `error.tag = true` → always sample.
3. Span naming conventions:
   - HTTP: `HTTP {method} {route}`.
   - DB: `db.{operation} {table}`.
   - RMQ: `rmq.publish {exchange}` / `rmq.consume {queue}`.
   - External HTTP: `http.client {host}`.
4. Add custom span attributes per service for business context: `order.id`, `merchant.id`, `product.id`.
5. Verify trace ID exits in HTTP response header `X-Trace-Id` for client correlation.

## Files to Create / Modify
- `pkg/obs/tracer.go`
- `pkg/chi/middleware.go` (add X-Trace-Id response header)

## Testing
- **Integration**: full checkout → open Tempo by trace_id → see all spans linked.
- **Manual**: induce error → trace 100% sampled despite low ratio.

## Done When
- [ ] Traces visible in Tempo.
- [ ] Error traces always sampled.
- [ ] Span names follow convention.
- [ ] Business attributes attached.
- [ ] `X-Trace-Id` header in response.
