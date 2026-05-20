# 34 — Inventory Schema + RLS

Read AGENTS.md first and follow strictly.

## Feature
Inventory database schema.

## Sub-Feature / Component
`inventory` schema with `stock` and `stock_reservations` tables; outbox; RLS for merchant scoping.

## Pre-requisites
- Completed: 33

## Implementation Steps
1. Migration `001_inventory.up.sql`:
   ```sql
   create schema if not exists inventory;
   create table inventory.stock (
     product_id uuid primary key references catalog.products(id) on delete cascade,
     merchant_id uuid not null,
     qty_available int not null check (qty_available >= 0),
     qty_reserved int not null default 0 check (qty_reserved >= 0),
     low_stock_threshold int not null default 5,
     updated_at timestamptz not null default now()
   );
   create index on inventory.stock(merchant_id);
   create table inventory.stock_reservations (
     id uuid primary key default gen_random_uuid(),
     product_id uuid not null references inventory.stock(product_id),
     order_id uuid not null,
     qty int not null check (qty > 0),
     expires_at timestamptz not null,
     status text not null default 'active' check (status in ('active','confirmed','released','expired')),
     created_at timestamptz not null default now()
   );
   create index on inventory.stock_reservations(order_id);
   create index on inventory.stock_reservations(expires_at) where status = 'active';
   ```
2. RLS policies:
   - `stock`: merchant SELECT/UPDATE own; admin all; internal service-role read for checkout.
   - `stock_reservations`: service-role only (no direct user access).
3. Outbox table.
4. Down migration drops cascade.

## Files to Create / Modify
- `services/inventory/migrations/001_inventory.{up,down}.sql`
- `services/inventory/migrations/001_inventory_rls_test.sql`

## Testing
- **Integration**: migrate + RLS test (merchant cannot see other merchant's stock).

## Done When
- [ ] Schema applied.
- [ ] RLS enforced.
- [ ] Down reverses.
- [ ] Indexes present.
