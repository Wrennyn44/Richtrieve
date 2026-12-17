-- Native Supabase Auth profile synchronization.
-- Keeps public profiles keyed by the Supabase Auth user UUID (auth.uid()).

create or replace function public.sync_supabase_profile(
  p_name text default null,
  p_email text default null,
  p_username text default null,
  p_student_id text default null,
  p_avatar_url text default null
)
returns public.profiles
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_email text := nullif(btrim(coalesce(p_email, '')), '');
  v_profile public.profiles%rowtype;
  v_name text := nullif(btrim(coalesce(p_name, '')), '');
  v_username text := nullif(btrim(coalesce(p_username, '')), '');
  v_student_id text := nullif(btrim(coalesce(p_student_id, '')), '');
  v_avatar_url text := nullif(btrim(coalesce(p_avatar_url, '')), '');
begin
  if v_user_id is null then
    raise exception 'An authenticated Supabase user is required.';
  end if;

  select * into v_profile
  from public.profiles
  where id = v_user_id
  limit 1;

  if found then
    update public.profiles
    set name = coalesce(nullif(name, ''), v_name, ''),
        email = coalesce(nullif(email, ''), v_email, ''),
        username = coalesce(username, v_username),
        student_id = coalesce(student_id, v_student_id),
        avatar_url = coalesce(avatar_url, v_avatar_url),
        updated_at = now()
    where id = v_user_id
    returning * into v_profile;
    return v_profile;
  end if;

  insert into public.profiles (
    id, name, email, username, student_id, avatar_url, role, account_status
  )
  values (
    v_user_id,
    coalesce(v_name, ''),
    coalesce(v_email, ''),
    v_username,
    v_student_id,
    v_avatar_url,
    'reporter',
    'Active'
  )
  returning * into v_profile;

  return v_profile;
end;
$$;

revoke all on function public.sync_supabase_profile(text, text, text, text, text) from public;
revoke execute on function public.sync_supabase_profile(text, text, text, text, text) from anon;
grant execute on function public.sync_supabase_profile(text, text, text, text, text) to authenticated;

NOTIFY pgrst, 'reload schema';
