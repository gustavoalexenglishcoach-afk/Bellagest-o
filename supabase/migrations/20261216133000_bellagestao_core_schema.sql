create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null default '', business_name text not null default '', phone text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.clients (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 name text not null, phone text, email text, notes text, created_at timestamptz not null default now()
);
create table public.services (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 name text not null, description text, price numeric(10,2) not null default 0 check (price >= 0),
 duration_minutes integer not null default 60 check (duration_minutes > 0), active boolean not null default true,
 created_at timestamptz not null default now()
);
create table public.appointments (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 client_id uuid references public.clients(id) on delete set null, service_id uuid references public.services(id) on delete set null,
 client_name text not null, service_name text not null, starts_at timestamptz not null, ends_at timestamptz,
 status text not null default 'scheduled' check (status in ('scheduled','confirmed','completed','cancelled','no_show')),
 price numeric(10,2) not null default 0 check (price >= 0), notes text, created_at timestamptz not null default now()
);
create table public.financial_entries (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 appointment_id uuid references public.appointments(id) on delete set null, description text not null,
 entry_type text not null check (entry_type in ('income','expense')), amount numeric(10,2) not null check (amount > 0),
 due_date date, paid_at timestamptz, payment_method text, created_at timestamptz not null default now()
);
create table public.inventory_products (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 name text not null, quantity numeric(10,2) not null default 0 check (quantity >= 0),
 minimum_quantity numeric(10,2) not null default 0 check (minimum_quantity >= 0), unit text not null default 'un',
 unit_cost numeric(10,2) not null default 0 check (unit_cost >= 0), created_at timestamptz not null default now()
);
create table public.inventory_movements (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 product_id uuid not null references public.inventory_products(id) on delete cascade,
 movement_type text not null check (movement_type in ('in','out','adjustment')),
 quantity numeric(10,2) not null check (quantity > 0), notes text, created_at timestamptz not null default now()
);
create table public.business_pages (
 id uuid primary key default gen_random_uuid(), user_id uuid not null unique references auth.users(id) on delete cascade,
 slug text unique, headline text not null default '', bio text not null default '', logo_url text, cover_url text,
 theme jsonb not null default '{"preset":"blush"}'::jsonb, published boolean not null default false,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create index clients_user_id_idx on public.clients(user_id);
create index services_user_id_idx on public.services(user_id);
create index appointments_user_start_idx on public.appointments(user_id, starts_at);
create index financial_entries_user_due_idx on public.financial_entries(user_id, due_date);
create index inventory_products_user_idx on public.inventory_products(user_id);
create index inventory_movements_user_product_idx on public.inventory_movements(user_id, product_id);
alter table public.profiles enable row level security;
alter table public.clients enable row level security;
alter table public.services enable row level security;
alter table public.appointments enable row level security;
alter table public.financial_entries enable row level security;
alter table public.inventory_products enable row level security;
alter table public.inventory_movements enable row level security;
alter table public.business_pages enable row level security;
create policy "profiles_select_own" on public.profiles for select to authenticated using ((select auth.uid()) = id);
create policy "profiles_insert_own" on public.profiles for insert to authenticated with check ((select auth.uid()) = id);
create policy "profiles_update_own" on public.profiles for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
do $$
declare t text;
begin
 foreach t in array array['clients','services','appointments','financial_entries','inventory_products','inventory_movements','business_pages']
 loop
  execute format('create policy %I on public.%I for select to authenticated using ((select auth.uid()) = user_id)', t || '_select_own', t);
  execute format('create policy %I on public.%I for insert to authenticated with check ((select auth.uid()) = user_id)', t || '_insert_own', t);
  execute format('create policy %I on public.%I for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id)', t || '_update_own', t);
  execute format('create policy %I on public.%I for delete to authenticated using ((select auth.uid()) = user_id)', t || '_delete_own', t);
 end loop;
end $$;
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.clients, public.services, public.appointments, public.financial_entries,
 public.inventory_products, public.inventory_movements, public.business_pages to authenticated;