# 74 — Grafana Dashboards

Read AGENTS.md first and follow strictly.

## Feature
Pre-built Grafana dashboards committed in repo for one-click import.

## Sub-Feature / Component
Three dashboards: Service Overview (RED per service), Business KPIs (orders/revenue/cart abandon), Audit Stream (live audit events with trace links).

## Pre-requisites
- Completed: 72, 73

## Implementation Steps
1. Build dashboards in Grafana UI:
   - **Service Overview**: per-service rate, error %, p50/p95/p99 latency; DB connection pool; outbox depth.
   - **Business KPIs**: orders/hour, revenue/day, payment success rate, cart→checkout funnel, top categories, low-stock count.
   - **Audit Stream**: live audit event table with trace links + filters.
2. Export each as JSON via Grafana UI → Settings → JSON Model.
3. Commit to `infra/grafana/dashboards/*.json`.
4. Add `infra/grafana/import.sh` using Grafana HTTP API to upsert dashboards on each deploy.

## Files to Create / Modify
- `infra/grafana/dashboards/{service-overview,business-kpis,audit-stream}.json`
- `infra/grafana/import.sh`
- `.github/workflows/deploy.yml` (call import.sh on main deploy)

## Testing
- **Manual**: import dashboards → all panels render with live data.

## Done When
- [ ] 3 dashboards committed.
- [ ] Import script idempotent.
- [ ] All panels render with real data.
- [ ] Audit dashboard links to Tempo trace by trace_id.
