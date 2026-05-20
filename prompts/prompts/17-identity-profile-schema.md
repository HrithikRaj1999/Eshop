# 17 — Identity Profile Schema + RLS

Read AGENTS.md first and follow strictly.

## Feature
User profile table extending Supabase Auth with app-specific fields.

## Sub-Feature / Component
`public.profiles` table FK to `auth.users(id)`, RLS policies for self-access + admin override, RLS verification test.

## Pre-requisites
- Completed: 16
- Supabase project running.

## Implementation Steps
1. Migration `001_profiles.up.sql`:
   ```sql
   create table public.profiles (
     id uuid primary key references auth.users(id) on delete cascade,
     full_name text not null,
     role text not null default 'buyer' check (role in ('buyer','merchant','admin')),
     phone text,
     address jsonb,
     is_blocked boolean not null default false,
     created_at timestamptz not null default now(),
     updated_at timestamptz not null default now()
   );
   alter table public.profiles enable row level security;
   create policy "own_select" on public.profiles
     for select using (auth.uid() = id);
   create policy "own_update" on public.profiles
     for update using (auth.uid() = id);
   create policy "admin_all" on public.profiles
     for all using (
       exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin')
     );
   create or replace function public.handle_new_user() returns trigger as $$
     begin
       insert into public.profiles (id, full_name, role)
       values (new.id, coalesce(new.raw_user_meta_data->>'full_name', new.email), 'buyer');
       return new;
     end;
   $$ language plpgsql security definer;
   create trigger on_auth_user_created
     after insert on auth.users
     for each row execute function public.handle_new_user();
   ```
2. Migration `001_profiles.down.sql` reverses all.
3. RLS test (`001_profiles_rls_test.sql`):
   - `SET LOCAL ROLE anon` → select returns 0 rows.
   - `SET LOCAL ROLE authenticated; SET LOCAL request.jwt.claim.sub = '<uuid>'` → returns own row only.
4. Apply via `migrate -path ./migrations -database $SUPABASE_DB_URL up`.

## Files to Create / Modify
- `services/identity/migrations/001_profiles.up.sql`
- `services/identity/migrations/001_profiles.down.sql`
- `services/identity/migrations/001_profiles_rls_test.sql`

## Testing
- **Integration**: run migrations + RLS test against local Postgres (dockertest).
- **Manual**: in Supabase Studio, sign up a user via Auth UI → row auto-created in `profiles`.

## Done When
- [ ] Migration applies clean.
- [ ] Down migration restores schema.
- [ ] RLS test passes.
- [ ] New auth signup auto-creates profile row.
