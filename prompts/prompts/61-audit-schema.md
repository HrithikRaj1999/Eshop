# 61 — Audit Schema + RLS

Read AGENTS.md first and follow strictly.

## Feature
Persistent audit log table.

## Sub-Feature / Component
`audit.events` table with all fields from event payload + indices for common queries + admin-only RLS.

## Pre-requisites
- Completed: 60

## Implementation Steps
1. Migration `001_audit.up.sql`:
   ```sql
   create schema if not exists audit;
   create table audit.events (
     id uuid primary key default gen_random_uuid(),
     event_id text unique not null,
     service text not null,
     entity_type text not null,
     entity_id text not null,
     action text not null,
     actor_id uuid,
     actor_role text,
     before_state jsonb,
     after_state jsonb,
     diff jsonb,
     ip_address inet,
     user_agent text,
     request_id text,
     trace_id text,
     occurred_at timestamptz not null,
     ingested_at timestamptz not null default now()
   );
   create index on audit.events(actor_id);
   create index on audit.events(entity_type, entity_id);
   create index on audit.events(service);
   create index on audit.events(occurred_at desc);
   create index on audit.events using gin (diff);
   ```
2. RLS: admin-only (`auth.uid()` has role admin). Even service role uses RLS — only audit consumer service has service-role key.
3. Partition by month for retention (optional, add later if volume warrants).
4. RLS test: anon → 0 rows, buyer → 0 rows, admin → all rows.

## Files to Create / Modify
- `services/audit/migrations/001_audit.{up,down}.sql`
- `services/audit/migrations/001_audit_rls_test.sql`

## Testing
- **Integration**: migrate + RLS test.

## Done When
- [ ] Schema applied with all indices.
- [ ] Admin-only RLS enforced.
- [ ] GIN index on `diff` enables JSON queries.
- [ ] `event_id` unique constraint prevents duplicate ingest.
