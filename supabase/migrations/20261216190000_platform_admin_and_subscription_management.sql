create schema if not exists private;

create table if not exists public.platform_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  plan text not null default 'free' check (plan in ('free','monthly','annual')),
  status text not null default 'trial' check (status in ('trial','active','pending','overdue','cancelled','suspended')),
  amount numeric(10,2) not null default 0 check (amount >= 0),
  billing_cycle_start date,
  billing_cycle_end date,
  paid_at timestamptz,
  payment_method text,
  payment_reference text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists subscriptions_user_created_idx
  on public.subscriptions(user_id, created_at desc);
create index if not exists subscriptions_status_idx
  on public.subscriptions(status);

create or replace function private.is_platform_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.platform_admins pa
    where pa.user_id = (select auth.uid())
  );
$$;

revoke all on function private.is_platform_admin() from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.is_platform_admin() to authenticated;

alter table public.platform_admins enable row level security;
alter table public.subscriptions enable row level security;

drop policy if exists "Admins can read own admin record" on public.platform_admins;
create policy "Admins can read own admin record"
on public.platform_admins for select to authenticated
using (user_id = (select auth.uid()));

drop policy if exists "Users can read own subscription" on public.subscriptions;
create policy "Users can read own subscription"
on public.subscriptions for select to authenticated
using (user_id = (select auth.uid()));

drop policy if exists "Platform admins can read all subscriptions" on public.subscriptions;
create policy "Platform admins can read all subscriptions"
on public.subscriptions for select to authenticated
using ((select private.is_platform_admin()));

drop policy if exists "Platform admins can insert subscriptions" on public.subscriptions;
create policy "Platform admins can insert subscriptions"
on public.subscriptions for insert to authenticated
with check ((select private.is_platform_admin()));

drop policy if exists "Platform admins can update subscriptions" on public.subscriptions;
create policy "Platform admins can update subscriptions"
on public.subscriptions for update to authenticated
using ((select private.is_platform_admin()))
with check ((select private.is_platform_admin()));

drop policy if exists "Platform admins can delete subscriptions" on public.subscriptions;
create policy "Platform admins can delete subscriptions"
on public.subscriptions for delete to authenticated
using ((select private.is_platform_admin()));

drop policy if exists "Platform admins can read all profiles" on public.profiles;
create policy "Platform admins can read all profiles"
on public.profiles for select to authenticated
using ((select private.is_platform_admin()));

grant select on public.platform_admins to authenticated;
grant select, insert, update, delete on public.subscriptions to authenticated;
