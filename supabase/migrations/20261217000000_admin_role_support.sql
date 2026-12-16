-- Allow both 'admin' and 'administrator' roles in public.profiles and public.is_admin()
-- so accounts configured with role = 'admin' pass all RLS moderation policies.

alter table public.profiles
  drop constraint if exists profiles_role_check;

alter table public.profiles
  add constraint profiles_role_check
  check (role in ('student', 'teacher', 'admin', 'administrator'));

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = (select auth.uid())
      and role in ('admin', 'administrator')
      and account_status = 'Active'
  );
$$;
