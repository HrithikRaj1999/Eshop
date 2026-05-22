# Stage 8 — Depth Pass: Audit + Observability

**Goal:** "who changed what, when" across all services, and one TraceID following
a request through HTTP + RabbitMQ. The final pattern layer before packaging.

**Roles:** Backend (audit consumer, OTel wiring). DevOps (Grafana Cloud, dashboards).

---

## 8.1 Audit emit everywhere — prompt [02](../../prompts/prompts/02-shared-pkg-skeleton.md) (audit part) + AGENTS.md §6
- `pkg/audit.Emit(ctx, Event{...})` on **every mutation** in every service built so far. Go back and add any missing ones.
- Publish to topic exchange `audit.events`.

## 8.2 Audit service — prompts [60](../../prompts/prompts/60-audit-skeleton.md)–[67](../../prompts/prompts/67-audit-kibana-dashboard.md)
- New `audit` service (on `workers` box): consume `audit.events` (`#`), write Postgres + ES `audit-v1`.
- Admin endpoints: list (filters), entity history, full-text search.
- Kibana audit dashboard.

## 8.3 Observability — prompts [70](../../prompts/prompts/70-otel-instrument-services.md)–[75](../../prompts/prompts/75-alerts-baseline.md)
- OTel SDK in every service; propagate W3C context incl. `traceparent` in AMQP headers.
- Loki log shipping (zerolog → Loki); Prometheus RED metrics; Tempo traces; Grafana dashboards; baseline alerts.

## 8.4 Admin frontend — prompts [95](../../prompts/prompts/95-admin-users.md)–[98](../../prompts/prompts/98-admin-analytics.md)
- Admin users, moderation, **live audit timeline**, analytics.

## Local verify
```bash
# do mutations across services → all appear in /admin/audit with actor + before/after
# checkout → Tempo shows ONE TraceID: gateway → order → inventory → RabbitMQ → notification
# Loki {service="order"} shows same trace_id
```

## Exit gate
- [ ] Every mutation from Stages 1–7 appears in the audit feed.
- [ ] One TraceID spans HTTP + the RabbitMQ hop in Tempo.
- [ ] Logs carry `trace_id`; RED metrics + dashboards render.
- [ ] Admin audit page live.
- [ ] Lint + tests green.

## Senior-dev note
Audit only works if earlier stages actually called `audit.Emit`. This stage is
the audit of your audit — if a mutation is missing from the feed, fix the source.
