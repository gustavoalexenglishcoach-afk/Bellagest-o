-- Keep the owner out of the professional customer list in the platform dashboard.
create or replace function public.platform_admin_overview()
returns table(
  user_id uuid, email text, full_name text, business_name text,
  plan text, subscription_status text, amount numeric,
  billing_cycle_end date, paid_at timestamptz, created_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if not private.is_platform_admin() then
    raise exception 'Acesso restrito ao administrador da plataforma';
  end if;
  return query
    select u.id, u.email::text,
      coalesce(p.full_name,'')::text,
      coalesce(p.business_name,'')::text,
      coalesce(s.plan,'free')::text,
      coalesce(s.status,'trial')::text,
      coalesce(s.amount,0)::numeric,
      s.billing_cycle_end, s.paid_at, u.created_at
    from auth.users u
    left join public.profiles p on p.id = u.id
    left join lateral (
      select ss.plan, ss.status, ss.amount, ss.billing_cycle_end, ss.paid_at
      from public.subscriptions ss
      where ss.user_id = u.id
      order by ss.updated_at desc nulls last, ss.created_at desc
      limit 1
    ) s on true
    where not exists (
      select 1 from public.platform_admins pa where pa.user_id = u.id
    )
    order by u.created_at desc;
end;
$function$;
