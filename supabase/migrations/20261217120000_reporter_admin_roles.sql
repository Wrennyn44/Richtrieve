alter table public.profiles
  drop constraint if exists profiles_role_check;

update public.profiles
set role = case role
  when 'student' then 'reporter'
  when 'user' then 'reporter'
  when 'administrator' then 'admin'
  else role
end
where role in ('student', 'user', 'administrator');

alter table public.profiles
  alter column role set default 'reporter';

alter table public.profiles
  add constraint profiles_role_check
  check (role in ('reporter', 'teacher', 'admin'));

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
      and role = 'admin'
      and account_status = 'Active'
  );
$$;

create or replace function public.can_submit_reports()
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
      and role in ('reporter', 'teacher', 'admin')
      and account_status = 'Active'
  );
$$;
