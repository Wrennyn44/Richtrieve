create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null default '',
  email text not null default '',
  username text,
  username_lower text generated always as (lower(btrim(username))) stored,
  student_id text,
  avatar_url text,
  items_reported_count integer not null default 0 check (items_reported_count >= 0),
  items_found_count integer not null default 0 check (items_found_count >= 0),
  role text not null default 'student'
    check (role in ('student', 'teacher', 'administrator')),
  account_status text not null default 'Active'
    check (account_status in ('Active', 'Suspended')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists profiles_username_lower_idx
  on public.profiles (username_lower)
  where username_lower is not null;

create table if not exists public.items (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(title) <= 120),
  description text not null default '' check (char_length(description) <= 2000),
  category text not null default 'Other',
  type text not null check (type in ('lost', 'found')),
  is_lost boolean not null default true,
  image_url text,
  image_key text,
  location_name text not null default 'Campus' check (char_length(location_name) <= 300),
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  distance_miles double precision not null default 0.2,
  reported_at timestamptz not null default now(),
  user_id uuid not null references public.profiles (id) on delete restrict,
  user_name text not null default 'Community Member',
  is_resolved boolean not null default false,
  status text not null default 'open' check (status in ('open', 'resolved')),
  approval_status text not null default 'pending'
    check (approval_status in ('pending', 'approved', 'rejected', 'removed')),
  moderated_by uuid references public.profiles (id),
  moderated_at timestamptz,
  moderation_action text,
  moderation_reason text,
  updated_at timestamptz not null default now()
);

create index if not exists items_public_feed_idx
  on public.items (reported_at desc)
  where approval_status = 'approved';

create index if not exists items_owner_idx on public.items (user_id, reported_at desc);

create table if not exists public.identity_verifications (
  item_id uuid primary key references public.items (id) on delete restrict,
  user_id uuid not null references public.profiles (id) on delete restrict,
  full_name text not null default '',
  email text not null default '',
  student_id_name text not null default '',
  student_id_image_url text,
  student_id_image_key text,
  status text not null default 'pending'
    check (status in ('pending', 'verified', 'rejected')),
  reviewed_by uuid references public.profiles (id),
  reviewed_at timestamptz,
  submitted_at timestamptz not null default now()
);

create table if not exists public.claims (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.items (id) on delete restrict,
  item_title text not null,
  claimant_id uuid not null references public.profiles (id) on delete restrict,
  claimant_name text not null,
  claimant_email text not null default '',
  ownership_details text not null check (char_length(ownership_details) >= 8),
  status text not null default 'Pending'
    check (status in ('Pending', 'Approved', 'Rejected')),
  submitted_at timestamptz not null default now(),
  reviewed_at timestamptz
);

create index if not exists claims_submitted_at_idx on public.claims (submitted_at desc);

create table if not exists public.moderation_events (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.items (id) on delete restrict,
  actor_uid uuid not null references public.profiles (id) on delete restrict,
  action text not null check (action in ('approve', 'reject', 'edit', 'remove')),
  changes jsonb not null default '{}'::jsonb,
  reason text,
  created_at timestamptz not null default now()
);

create index if not exists moderation_events_item_idx
  on public.moderation_events (item_id, created_at desc);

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
      and role = 'administrator'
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
      and role in ('student', 'teacher', 'administrator')
      and account_status = 'Active'
  );
$$;

create or replace function public.resolve_username_email(p_username text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select email
  from public.profiles
  where username_lower = lower(btrim(p_username))
    and account_status = 'Active'
  limit 1;
$$;

create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, name, email, username, student_id, avatar_url)
  values (
    new.id,
    coalesce(nullif(btrim(new.raw_user_meta_data ->> 'name'), ''), ''),
    coalesce(new.email, ''),
    nullif(btrim(new.raw_user_meta_data ->> 'username'), ''),
    nullif(btrim(new.raw_user_meta_data ->> 'student_id'), ''),
    nullif(new.raw_user_meta_data ->> 'avatar_url', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_auth_user();

create or replace function public.submit_item(p_item jsonb, p_identity jsonb)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_item_id uuid;
  v_profile public.profiles%rowtype;
  v_title text := btrim(coalesce(p_item ->> 'title', ''));
  v_description text := coalesce(p_item ->> 'description', '');
  v_type text := p_item ->> 'type';
  v_latitude double precision := (p_item ->> 'latitude')::double precision;
  v_longitude double precision := (p_item ->> 'longitude')::double precision;
  v_image_key text := nullif(p_item ->> 'image_key', '');
  v_student_id_key text := nullif(p_identity ->> 'student_id_image_key', '');
begin
  if v_user_id is null or not public.can_submit_reports() then
    raise exception 'An active account is required to submit a report.';
  end if;
  if v_title = '' or char_length(v_title) > 120
      or char_length(v_description) > 2000
      or v_type not in ('lost', 'found')
      or v_latitude not between -90 and 90
      or v_longitude not between -180 and 180 then
    raise exception 'The report contains invalid fields.';
  end if;
  if v_image_key is not null and not exists (
    select 1 from storage.objects
    where bucket_id = 'report-images'
      and name = v_image_key
      and owner_id = v_user_id::text
  ) then
    raise exception 'The report image is not owned by this account.';
  end if;
  if v_student_id_key is not null and not exists (
    select 1 from storage.objects
    where bucket_id = 'student-id-images'
      and name = v_student_id_key
      and owner_id = v_user_id::text
  ) then
    raise exception 'The student ID image is not owned by this account.';
  end if;

  select * into v_profile from public.profiles where id = v_user_id;
  insert into public.items (
    title, description, category, type, is_lost, image_url, image_key,
    location_name, latitude, longitude, user_id, user_name, approval_status
  )
  values (
    v_title,
    v_description,
    coalesce(nullif(p_item ->> 'category', ''), 'Other'),
    v_type,
    v_type = 'lost',
    nullif(p_item ->> 'image_url', ''),
    v_image_key,
    coalesce(nullif(btrim(p_item ->> 'location_name'), ''), 'Campus'),
    v_latitude,
    v_longitude,
    v_user_id,
    coalesce(nullif(v_profile.name, ''), 'Community Member'),
    'pending'
  )
  returning id into v_item_id;

  insert into public.identity_verifications (
    item_id, user_id, full_name, email, student_id_name,
    student_id_image_url, student_id_image_key, status
  )
  values (
    v_item_id,
    v_user_id,
    coalesce(p_identity ->> 'full_name', ''),
    coalesce(auth.jwt() ->> 'email', ''),
    coalesce(p_identity ->> 'student_id_name', ''),
    nullif(p_identity ->> 'student_id_image_url', ''),
    v_student_id_key,
    'pending'
  );

  update public.profiles
  set items_reported_count = items_reported_count + 1,
      updated_at = now()
  where id = v_user_id;
  return v_item_id;
end;
$$;

create or replace function public.submit_claim(p_item_id uuid, p_ownership_details text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_item public.items%rowtype;
  v_profile public.profiles%rowtype;
  v_claim_id uuid;
  v_details text := btrim(coalesce(p_ownership_details, ''));
begin
  if v_user_id is null then
    raise exception 'Sign in before submitting an ownership claim.';
  end if;
  if char_length(v_details) < 8 then
    raise exception 'Provide at least 8 characters describing your ownership.';
  end if;
  select * into v_item from public.items
  where id = p_item_id and approval_status = 'approved';
  if not found then
    raise exception 'The report is unavailable for claims.';
  end if;
  if v_item.user_id = v_user_id then
    raise exception 'You cannot submit a claim for your own report.';
  end if;
  select * into v_profile from public.profiles where id = v_user_id;

  insert into public.claims (
    item_id, item_title, claimant_id, claimant_name, claimant_email,
    ownership_details, status
  )
  values (
    v_item.id,
    v_item.title,
    v_user_id,
    coalesce(nullif(v_profile.name, ''), 'Community member'),
    coalesce(auth.jwt() ->> 'email', ''),
    v_details,
    'Pending'
  )
  returning id into v_claim_id;
  return v_claim_id;
end;
$$;

create or replace function public.moderate_item(
  p_item_id uuid,
  p_action text,
  p_reason text default null,
  p_location_name text default null,
  p_latitude double precision default null,
  p_longitude double precision default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_item public.items%rowtype;
  v_changes jsonb := '{}'::jsonb;
  v_reason text := nullif(btrim(p_reason), '');
begin
  if not public.is_admin() then
    raise exception 'Administrator access is required.';
  end if;
  if p_action not in ('approve', 'reject', 'edit', 'remove') then
    raise exception 'Unsupported moderation action.';
  end if;
  select * into v_item from public.items where id = p_item_id for update;
  if not found then
    raise exception 'The report no longer exists.';
  end if;
  if p_action = 'edit' then
    if p_location_name is null or char_length(btrim(p_location_name)) > 300
        or p_latitude is null or p_latitude not between -90 and 90
        or p_longitude is null or p_longitude not between -180 and 180 then
      raise exception 'Valid map coordinates and location are required.';
    end if;
    v_changes := jsonb_build_object(
      'location_name', btrim(p_location_name),
      'latitude', p_latitude,
      'longitude', p_longitude
    );
    update public.items
    set location_name = btrim(p_location_name),
        latitude = p_latitude,
        longitude = p_longitude,
        moderated_by = auth.uid(),
        moderated_at = now(),
        moderation_action = p_action,
        moderation_reason = v_reason,
        updated_at = now()
    where id = p_item_id;
  else
    update public.items
    set approval_status = case p_action
          when 'approve' then 'approved'
          when 'reject' then 'rejected'
          else 'removed'
        end,
        moderated_by = auth.uid(),
        moderated_at = now(),
        moderation_action = p_action,
        moderation_reason = v_reason,
        updated_at = now()
    where id = p_item_id;
  end if;

  insert into public.moderation_events (item_id, actor_uid, action, changes, reason)
  values (p_item_id, auth.uid(), p_action, v_changes, v_reason);
end;
$$;

alter table public.profiles enable row level security;
alter table public.items enable row level security;
alter table public.identity_verifications enable row level security;
alter table public.claims enable row level security;
alter table public.moderation_events enable row level security;

drop policy if exists "Profiles visible to owner and admins" on public.profiles;
create policy "Profiles visible to owner and admins"
  on public.profiles for select to authenticated
  using (id = (select auth.uid()) or (select public.is_admin()));

drop policy if exists "Profiles editable by owner and admins" on public.profiles;
create policy "Profiles editable by owner and admins"
  on public.profiles for update to authenticated
  using (id = (select auth.uid()) or (select public.is_admin()))
  with check (id = (select auth.uid()) or (select public.is_admin()));

drop policy if exists "Approved reports are public" on public.items;
create policy "Approved reports are public"
  on public.items for select to anon, authenticated
  using (
    approval_status = 'approved'
    or user_id = (select auth.uid())
    or (select public.is_admin())
  );

drop policy if exists "Users submit their own reports" on public.items;
create policy "Users submit their own reports"
  on public.items for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and approval_status = 'pending'
    and (select public.can_submit_reports())
  );

drop policy if exists "Admins update reports" on public.items;
create policy "Admins update reports"
  on public.items for update to authenticated
  using ((select public.is_admin()))
  with check ((select public.is_admin()));

drop policy if exists "Identity data visible to owner and admins" on public.identity_verifications;
create policy "Identity data visible to owner and admins"
  on public.identity_verifications for select to authenticated
  using (user_id = (select auth.uid()) or (select public.is_admin()));

drop policy if exists "Admins update identity status" on public.identity_verifications;
create policy "Admins update identity status"
  on public.identity_verifications for update to authenticated
  using ((select public.is_admin()))
  with check ((select public.is_admin()));

drop policy if exists "Claims visible to claimant and admins" on public.claims;
create policy "Claims visible to claimant and admins"
  on public.claims for select to authenticated
  using (claimant_id = (select auth.uid()) or (select public.is_admin()));

drop policy if exists "Admins update claims" on public.claims;
create policy "Admins update claims"
  on public.claims for update to authenticated
  using ((select public.is_admin()))
  with check ((select public.is_admin()));

drop policy if exists "Moderation events visible to admins" on public.moderation_events;
create policy "Moderation events visible to admins"
  on public.moderation_events for select to authenticated
  using ((select public.is_admin()));

revoke all on public.profiles, public.items, public.identity_verifications,
  public.claims, public.moderation_events from anon, authenticated;
grant select on public.profiles to authenticated;
grant update (name, email, username, student_id, avatar_url, updated_at)
  on public.profiles to authenticated;
grant select on public.items to anon, authenticated;
grant insert, update on public.items to authenticated;
grant select, update on public.identity_verifications to authenticated;
grant select, update on public.claims to authenticated;
grant select on public.moderation_events to authenticated;

revoke all on function public.is_admin() from public;
revoke all on function public.can_submit_reports() from public;
revoke all on function public.resolve_username_email(text) from public;
revoke all on function public.submit_item(jsonb, jsonb) from public;
revoke all on function public.submit_claim(uuid, text) from public;
revoke all on function public.moderate_item(uuid, text, text, text, double precision, double precision) from public;
grant execute on function public.is_admin() to anon, authenticated;
grant execute on function public.can_submit_reports() to authenticated;
grant execute on function public.resolve_username_email(text) to anon, authenticated;
grant execute on function public.submit_item(jsonb, jsonb) to authenticated;
grant execute on function public.submit_claim(uuid, text) to authenticated;
grant execute on function public.moderate_item(uuid, text, text, text, double precision, double precision) to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('report-images', 'report-images', true, 10485760, array['image/jpeg', 'image/png', 'image/webp']),
  ('student-id-images', 'student-id-images', false, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

do $$
begin
  if not exists (
    select 1 from storage.buckets
    where id = 'report-images'
      and public = true
      and file_size_limit = 10485760
      and allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp']::text[]
  ) then
    raise exception 'Configure the report-images bucket as public with the expected size and MIME limits.';
  end if;
  if not exists (
    select 1 from storage.buckets
    where id = 'student-id-images'
      and public = false
      and file_size_limit = 5242880
      and allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp']::text[]
  ) then
    raise exception 'Configure the student-id-images bucket as private with the expected size and MIME limits.';
  end if;
end;
$$;

drop policy if exists "Owners upload report images" on storage.objects;
create policy "Owners upload report images"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'report-images'
    and (storage.foldername(name))[1] = 'items'
    and (storage.foldername(name))[2] = (select auth.uid())::text
  );

drop policy if exists "Owners read private student ID images" on storage.objects;
create policy "Owners read private student ID images"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'student-id-images'
    and (storage.foldername(name))[1] = 'student-ids'
    and (
      (storage.foldername(name))[2] = (select auth.uid())::text
      or (select public.is_admin())
    )
  );

drop policy if exists "Owners upload private student ID images" on storage.objects;
create policy "Owners upload private student ID images"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'student-id-images'
    and (storage.foldername(name))[1] = 'student-ids'
    and (storage.foldername(name))[2] = (select auth.uid())::text
  );

drop policy if exists "Admins delete application images" on storage.objects;
create policy "Admins delete application images"
  on storage.objects for delete to authenticated
  using (
    bucket_id in ('report-images', 'student-id-images')
    and (select public.is_admin())
  );

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'items'
  ) then
    alter publication supabase_realtime add table public.items;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'profiles'
  ) then
    alter publication supabase_realtime add table public.profiles;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'identity_verifications'
  ) then
    alter publication supabase_realtime add table public.identity_verifications;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'claims'
  ) then
    alter publication supabase_realtime add table public.claims;
  end if;
end;
$$;
