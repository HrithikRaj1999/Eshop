# 41 — Order Schema + RLS + Outbox

Read AGENTS.md first and follow strictly.

## Feature
Order database schema.

## Sub-Feature / Component
`orders` schema with `orders`, `order_items`, `payments`, `shipment_tracking`, `export_jobs`, `outbox` tables; RLS policies; indices for buyer/merchant/admin queries.

## Pre-requisites
- Completed: 40

## Implementation Steps
1. Migration `001_orders.up.sql`:
   ```sql
   create schema if not exists orders;
   create table orders.orders (
     id uuid primary key default gen_random_uuid(),
     buyer_id uuid not null references auth.users(id),
     status text not null default 'pending'
       check (status in ('pending','paid','packed','shipped','delivered','cancelled','refunded')),
     subtotal_paise bigint not null,
     shipping_paise bigint not null default 0,
     total_paise bigint not null,
     shipping_address jsonb not null,
     razorpay_order_id text unique,
     placed_at timestamptz not null default now(),
     paid_at timestamptz,
     shipped_at timestamptz,
     delivered_at timestamptz
   );
   create index on orders.orders(buyer_id);
   create index on orders.orders(status);
   create index on orders.orders(placed_at desc);
   create table orders.order_items (
     id uuid primary key default gen_random_uuid(),
     order_id uuid not null references orders.orders(id) on delete cascade,
     product_id uuid not null,
     merchant_id uuid not null,
     title_snapshot text not null,
     qty int not null check (qty > 0),
     unit_price_paise bigint not null,
     line_total_paise bigint not null
   );
   create index on orders.order_items(merchant_id);
   create table orders.payments (
     id uuid primary key default gen_random_uuid(),
     order_id uuid not null references orders.orders(id),
     razorpay_payment_id text unique,
     amount_paise bigint not null,
     status text not null check (status in ('created','authorized','captured','failed','refunded')),
     method text,
     created_at timestamptz not null default now(),
     captured_at timestamptz
   );
   create table orders.shipment_tracking (
     id uuid primary key default gen_random_uuid(),
     order_id uuid not null references orders.orders(id),
     provider text not null,
     tracking_number text not null,
     status text not null default 'created',
     last_event jsonb,
     updated_at timestamptz not null default now()
   );
   create table orders.export_jobs (
     id uuid primary key default gen_random_uuid(),
     buyer_id uuid not null,
     params jsonb not null,
     status text not null default 'queued' check (status in ('queued','processing','done','failed')),
     result_url text,
     error text,
     created_at timestamptz not null default now(),
     completed_at timestamptz
   );
   ```
2. Outbox table mirror.
3. RLS:
   - `orders`: buyer SELECT own; merchant SELECT where exists order_item with own merchant_id; admin all.
   - `order_items`: same scoping via parent order.
   - `payments`: service-role only (sensitive).
   - `shipment_tracking`: same as orders.
4. RLS test.

## Files to Create / Modify
- `services/order/migrations/001_orders.{up,down}.sql`
- `services/order/migrations/001_orders_rls_test.sql`

## Testing
- **Integration**: migrate clean; RLS test covers buyer/merchant/admin/anon paths.

## Done When
- [ ] Schema applied.
- [ ] All 6 tables + outbox present.
- [ ] RLS covers cross-tenant scenarios.
- [ ] Indices on hot query paths.
