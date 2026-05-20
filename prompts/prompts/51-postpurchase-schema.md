# 51 — Post-Purchase Schema + RLS

Read AGENTS.md first and follow strictly.

## Feature
Returns + replacements tables.

## Sub-Feature / Component
`postpurchase` schema; tables `returns`, `replacements`; RLS for buyer/merchant/admin scoping.

## Pre-requisites
- Completed: 50

## Implementation Steps
1. Migration `001_postpurchase.up.sql`:
   ```sql
   create schema if not exists postpurchase;
   create table postpurchase.returns (
     id uuid primary key default gen_random_uuid(),
     order_id uuid not null,
     order_item_id uuid not null,
     buyer_id uuid not null,
     merchant_id uuid not null,
     reason text not null,
     qty int not null check (qty > 0),
     status text not null default 'requested'
       check (status in ('requested','approved','rejected','received','refunded','closed')),
     refund_amount_paise bigint,
     razorpay_refund_id text unique,
     evidence_images jsonb default '[]'::jsonb,
     merchant_note text,
     created_at timestamptz not null default now(),
     updated_at timestamptz not null default now()
   );
   create index on postpurchase.returns(buyer_id);
   create index on postpurchase.returns(merchant_id);
   create index on postpurchase.returns(status);
   create table postpurchase.replacements (
     id uuid primary key default gen_random_uuid(),
     return_id uuid references postpurchase.returns(id),
     order_id uuid not null,
     buyer_id uuid not null,
     merchant_id uuid not null,
     status text not null default 'requested'
       check (status in ('requested','approved','shipped','delivered','closed')),
     replacement_order_id uuid,
     created_at timestamptz not null default now()
   );
   ```
2. Outbox table.
3. RLS: buyer sees own; merchant sees own; admin all.
4. RLS test.

## Files to Create / Modify
- `services/postpurchase/migrations/001_postpurchase.{up,down}.sql`
- `services/postpurchase/migrations/001_postpurchase_rls_test.sql`

## Testing
- **Integration**: migrate + RLS test.

## Done When
- [ ] Schema applied.
- [ ] RLS test passes.
- [ ] Down clean.
