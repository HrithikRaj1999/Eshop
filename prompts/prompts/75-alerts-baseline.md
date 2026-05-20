# 75 — Alerts Baseline

Read AGENTS.md first and follow strictly.

## Feature
Baseline alert rules in Grafana for production incidents.

## Sub-Feature / Component
Grafana alert rules + notification channel (email + optional Slack webhook).

## Pre-requisites
- Completed: 74

## Implementation Steps
1. Define alerts in Grafana (export YAML to repo):
   - **High error rate**: `rate(http_requests_total{status=~"5.."}[5m]) / rate(http_requests_total[5m]) > 0.01` per service.
   - **High latency**: p99 latency > 1s for 5 min per service.
   - **Queue backlog**: `rmq_queue_depth > 1000` for any queue.
   - **Outbox backlog**: `outbox_pending_total > 500` for 10 min.
   - **DB connection saturation**: `pgxpool_acquired / pgxpool_total > 0.9`.
   - **Payment failure spike**: `rate(payments_failed_total[10m]) > 0.05`.
   - **Audit lag**: `audit_events_ingested_total` flat for 10 min while business events flowing.
2. Notification channel:
   - Free: email to ops mailbox.
   - Optional: Slack incoming webhook (free for personal workspaces).
3. Commit alert rules YAML to `infra/grafana/alerts/`.

## Files to Create / Modify
- `infra/grafana/alerts/*.yaml`

## Testing
- **Manual**: induce errors → alert fires → notification received.

## Done When
- [ ] 7 alerts defined.
- [ ] Notification channel works.
- [ ] Alerts commit-tracked.
- [ ] Runbook link per alert (in description field).
