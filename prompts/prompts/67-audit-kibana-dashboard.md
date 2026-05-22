# 67 — Audit Kibana Dashboard

Read AGENTS.md first and follow strictly.

## Feature
Kibana dashboard for ops to visualise audit activity in real time.

## Sub-Feature / Component
Saved searches, visualisations, dashboard JSON committed to repo for import.

## Pre-requisites
- Completed: 63

## Implementation Steps
1. In Kibana (`http://localhost:5601` dev, or the `search` box via SSH tunnel in prod):
   - Create index pattern `audit-*`.
   - Build saved searches:
     - All admin actions (last 24h).
     - All mutations by service.
     - Errors / failed events.
   - Build visualisations:
     - Events per service per hour (area chart).
     - Top actors (table).
     - Action distribution (pie).
     - Live timeline (data table sorted desc).
   - Assemble into dashboard "Eshop Audit Overview".
2. Export dashboard via Kibana → Saved Objects → Export → `dashboards/audit-overview.ndjson`.
3. Commit to `services/audit/dashboards/audit-overview.ndjson`.
4. Add import script `services/audit/scripts/import-kibana.sh` that POSTs the ndjson via Kibana API.

## Files to Create / Modify
- `services/audit/dashboards/audit-overview.ndjson`
- `services/audit/scripts/import-kibana.sh`
- `services/audit/README.md` (Kibana setup steps)

## Testing
- **Manual**: import dashboard into a fresh Kibana → all panels render → live data updates.

## Done When
- [ ] Dashboard imports cleanly.
- [ ] All panels visualise data.
- [ ] Live timeline updates as new events arrive.
- [ ] Dashboard JSON committed.
