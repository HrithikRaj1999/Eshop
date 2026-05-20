# 22 — Catalog Schema + RLS

Read AGENTS.md first and follow strictly.

## Feature
Catalog database schema with row-level security.

## Sub-Feature / Component
`catalog` schema (separate from `public`); tables `products`, `categories`, `product_categories`; outbox table; RLS policies per role.

## Pre-requisites
- Completed: 21

## Implementation Steps
1. Migration `001_catalog_schema.up.sql`:
   ```sql
   create schema if not exists catalog;
   create table catalog.products (
     id uuid primary key default gen_random_uuid(),
     merchant_id uuid not null references auth.users(id),
     title text not null,
     description text,
     price_inr_paise bigint not null check (price_inr_paise > 0),
     currency text not null default 'INR',
     images jsonb not null default '[]'::jsonb,
     attributes jsonb not null default '{}'::jsonb,
     status text not null default 'active' check (status in ('active','hidden','removed')),
     created_at timestamptz not null default now(),
     updated_at timestamptz not null default now()
   );
   create index on catalog.products(merchant_id);
   create index on catalog.products(status);
   create table catalog.categories (
     id uuid primary key default gen_random_uuid(),
     slug text unique not null,
     name text not null,
     parent_id uuid references catalog.categories(id)
   );
   create table catalog.product_categories (
     product_id uuid references catalog.products(id) on delete cascade,
     category_id uuid references catalog.categories(id) on delete cascade,
     primary key (product_id, category_id)
   );
   ```
2. Outbox table `catalog.outbox` (same shape as identity outbox).
3. RLS policies:
   - `products`: public SELECT where status='active'; merchant INSERT/UPDATE/DELETE own; admin all.
   - `categories`: public SELECT; admin INSERT/UPDATE/DELETE.
4. Down migration drops schema cascade.
5. RLS test verifies merchant cannot edit another merchant's product.

## Files to Create / Modify
- `services/catalog/migrations/001_catalog_schema.{up,down}.sql`
- `services/catalog/migrations/001_catalog_schema_rls_test.sql`

## Testing
- **Integration**: migrate + RLS test pass against dockertest Postgres.
- **Manual**: Supabase Studio → as merchant A try to update merchant B's product → blocked.

## Done When
- [ ] Schema applied.
- [ ] All RLS policies present.
- [ ] RLS test passes.
- [ ] `down.sql` cleanly reverses.
