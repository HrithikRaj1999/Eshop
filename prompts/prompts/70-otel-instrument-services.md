# 70 — OTel Instrument All Services

Read AGENTS.md first and follow strictly.

## Feature
Every service emits traces via OTLP HTTP to Grafana Cloud Tempo (or local Jaeger in dev).

## Sub-Feature / Component
OTel SDK init helper applied uniformly; HTTP client + server instrumentation; pgx + go-redis + amqp091 instrumentation.

## Pre-requisites
- Completed: 05
- Grafana Cloud OTLP endpoint + auth token in env.

## Implementation Steps
1. `pkg/obs/tracer.go` extension:
   - Accept `OTLP_ENDPOINT`, `OTLP_HEADERS` env.
   - W3C TraceContext propagator + Baggage propagator.
   - Batch span processor with 5s flush.
2. Add instrumentation libraries:
   - `go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp` for HTTP server + client.
   - `github.com/exaring/otelpgx` for pgx.
   - `github.com/redis/go-redis/extra/redisotel/v9` for Redis.
   - `github.com/rabbitmq/amqp091-go` is not auto-instrumented — manual span around publish/consume in `pkg/events`.
3. Apply in every service's `cmd/main.go`:
   - `tracerShutdown := obs.Init(ctx, "service-name")`
   - Wrap http.Handler with `otelhttp.NewHandler`.
   - Wrap http.Client transport with `otelhttp.NewTransport`.
   - Wrap pgxpool with otelpgx.
4. Ensure `traceparent` header propagates across all inter-service hops.

## Files to Create / Modify
- `pkg/obs/tracer.go`
- Every `services/*/cmd/main.go`
- `pkg/events/publisher.go` + `consumer.go` (add manual spans)
- `pkg/db/pool.go` (apply otelpgx)
- `pkg/redis/client.go` (apply redisotel)

## Testing
- **Integration**: end-to-end request from gateway → catalog → ES; full trace visible in Jaeger with all spans linked by `traceparent`.
- **Manual**: open trace in Jaeger / Tempo — gateway, catalog, ES query, response should all appear as one connected trace.

## Done When
- [ ] Every service emits spans.
- [ ] Inter-service trace propagation works.
- [ ] DB queries appear as child spans.
- [ ] RabbitMQ publish/consume appear as spans.
- [ ] No `traceparent` lost across hops.
