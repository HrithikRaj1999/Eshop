# 14 — Gateway Reverse-Proxy Routing

Read AGENTS.md first and follow strictly.

## Feature
Route incoming requests to the correct backend service.

## Sub-Feature / Component
Reverse-proxy handlers via `net/http/httputil.NewSingleHostReverseProxy`, path-prefix to service mapping table, trace propagation across hops, circuit breaker per backend.

## Pre-requisites
- Completed: 13

## Implementation Steps
1. `services/gateway/internal/router/routes.go`:
   - Define map `prefix → upstream URL`:
     - `/profile/` → `IDENTITY_URL`
     - `/products/`, `/categories/`, `/upload/` → `CATALOG_URL`
     - `/cart/` → `CART_URL`
     - `/orders/` → `ORDER_URL`
     - `/inventory/` → `INVENTORY_URL`
     - `/returns/`, `/replacements/` → `POSTPURCHASE_URL`
     - `/admin/audit/` → `AUDIT_URL`
     - `/admin/users/` → `IDENTITY_URL`
     - `/admin/products/` → `CATALOG_URL`
     - `/admin/orders/` → `ORDER_URL`
     - `/admin/returns/` → `POSTPURCHASE_URL`
2. `services/gateway/internal/router/proxy.go`:
   - `NewProxy(upstream string) http.Handler` — `httputil.NewSingleHostReverseProxy` with `ModifyResponse` to log status, `ErrorHandler` returning 502.
   - Inject `X-User-ID`, `X-User-Role`, `X-Request-ID`, `traceparent` headers before forwarding.
3. Wrap each proxy with `sony/gobreaker` circuit breaker per upstream (open after 5 consecutive failures, half-open after 30s).
4. Mount in main router under their prefixes.

## Files to Create / Modify
- `services/gateway/internal/router/routes.go`
- `services/gateway/internal/router/proxy.go`
- `services/gateway/cmd/main.go`

## Testing
- **Unit**: routing table tested with sample paths; proxy forwards headers.
- **Integration**: spin up dummy backend on port 9000, configure as `CATALOG_URL=http://localhost:9000`, gateway forwards `/products` correctly.
- **Manual**: with all services running, `curl localhost:8080/products` returns catalog response.

## Done When
- [ ] All prefixes routed.
- [ ] Upstream headers injected.
- [ ] Trace context propagates (span shows gateway → catalog hop in Jaeger).
- [ ] Circuit breaker opens on repeated upstream 500s.
