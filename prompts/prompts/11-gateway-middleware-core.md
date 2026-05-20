# 11 — Gateway Core Middleware

Read AGENTS.md first and follow strictly.

## Feature
Cross-cutting middleware chain wired into gateway.

## Sub-Feature / Component
RequestID, Logger, Tracer, Recover, CORS, Metrics — applied to every route.

## Pre-requisites
- Completed: 05, 10

## Implementation Steps
1. In `services/gateway/cmd/main.go`, wire middleware in order:
   - `pkg/chi.RequestID` → assigns/propagates `X-Request-ID`.
   - `pkg/chi.Tracer` → starts OTel span per request.
   - `pkg/chi.Logger` → emits structured log line per request (method, path, status, latency_ms, user_id, request_id, trace_id).
   - `pkg/chi.Recover` → recovers from panic, logs stack, returns 500.
   - `pkg/chi.CORS` → allowlist from env `CORS_ORIGINS` (comma-separated).
   - `pkg/chi.Metrics` → records RED histograms.
2. Order matters: RequestID first so all downstream middleware see it.
3. CORS preflight `OPTIONS` returns 204.

## Files to Create / Modify
- `services/gateway/cmd/main.go` (router wiring)
- `pkg/chi/middleware.go` (if missing helpers, add)

## Testing
- **Unit**: each middleware tested in isolation (httptest).
- **Integration**: send request, inspect log JSON has all fields, response includes `X-Request-ID`, panic in handler → 500 + stack logged.
- **Manual**: `curl -H 'Origin: http://localhost:5173' -v ...` → CORS headers present for allowlisted origin.

## Done When
- [ ] All 6 middleware applied.
- [ ] Log line per request emitted as JSON.
- [ ] Panic does not crash service.
- [ ] CORS preflight works for frontend origin.
