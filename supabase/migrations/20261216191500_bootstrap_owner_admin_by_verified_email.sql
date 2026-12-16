create table if not exists private.platform_admin_emails (
  email text primary key,
  created_at timestamptz not null default now()
);
revoke all on private.platform_admin_emails from public, anon, authenticated;

insert into private.platform_admin_emails(email)
values ('gustavo.alexenglishcoach@gmail.com')
on conflict (email) do nothing;

create or replace function private.assign_platform_admin_by_email()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.email is not null and exists (
    select 1 from private.platform_admin_emails a
    where lower(a.email) = lower(new.email)
  ) then
    insert into public.platform_admins(user_id)
    values (new.id)
    on conflict (user_id) do nothing;
  end if;
  return new;
end;
$$;

revoke all on function private.assign_platform_admin_by_email() from public, anon, authenticated;
drop trigger if exists assign_platform_admin_after_signup on auth.users;
create trigger assign_platform_admin_after_signup
after insert on auth.users
for each row execute function private.assign_platform_admin_by_email();
