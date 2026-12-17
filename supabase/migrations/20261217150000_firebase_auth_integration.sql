-- Unified Firebase Authentication + Supabase Database & Storage Integration
-- Preserves all existing profiles, items, claims, identity_verifications,
-- moderation_events, and notifications rows while linking Firebase UIDs via JWT sub.

alter table public.profiles
  drop constraint if exists profiles_id_fkey;

alter table public.profiles
  alter column id set default gen_random_uuid();

alter table public.profiles
  add column if not exists firebase_uid text;

create unique index if not exists profiles_firebase_uid_idx
  on public.profiles (firebase_uid)
  where firebase_uid is not null;

create or replace function public.current_firebase_uid()
returns text
language sql
stable
set search_path = ''
as $$
  select nullif((select auth.jwt() ->> 'sub'), '');
$$;

create or replace function public.current_profile_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select id
  from public.profiles
  where firebase_uid = (select auth.jwt() ->> 'sub')
     or id::text = (select auth.jwt() ->> 'sub')
  limit 1;
$$;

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
    where id = (select public.current_profile_id())
      and role in ('admin', 'administrator')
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
    where id = (select public.current_profile_id())
      and role in ('reporter', 'student', 'teacher', 'admin', 'administrator')
      and account_status = 'Active'
  );
$$;

create or replace function public.sync_firebase_profile(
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
  v_sub text := nullif((select auth.jwt() ->> 'sub'), '');
  v_jwt_email text := nullif(btrim(coalesce(auth.jwt() ->> 'email', p_email, '')), '');
  v_email_verified boolean := coalesce((auth.jwt() ->> 'email_verified')::boolean, false);
  v_profile public.profiles%rowtype;
  v_clean_name text := nullif(btrim(coalesce(p_name, '')), '');
  v_clean_username text := nullif(btrim(coalesce(p_username, '')), '');
  v_clean_student_id text := nullif(btrim(coalesce(p_student_id, '')), '');
  v_clean_avatar text := nullif(btrim(coalesce(p_avatar_url, '')), '');
begin
  if v_sub is null then
    raise exception 'A valid Firebase authentication token is required.';
  end if;

  select * into v_profile
  from public.profiles
  where firebase_uid = v_sub
     or id::text = v_sub
  limit 1;

  -- Safely link an existing migrated Supabase Auth profile by verified email.
  if not found and v_jwt_email is not null and v_email_verified then
    select * into v_profile
    from public.profiles
    where lower(email) = lower(v_jwt_email)
      and (firebase_uid is null or firebase_uid = v_sub)
    limit 1;
  end if;

  if found then
    update public.profiles
    set firebase_uid = coalesce(firebase_uid, v_sub),
        name = coalesce(nullif(name, ''), v_clean_name, ''),
        email = coalesce(nullif(email, ''), v_jwt_email, ''),
        username = coalesce(username, v_clean_username),
        student_id = coalesce(student_id, v_clean_student_id),
        avatar_url = coalesce(avatar_url, v_clean_avatar),
        updated_at = now()
    where id = v_profile.id
    returning * into v_profile;
    return v_profile;
  end if;

  insert into public.profiles (
    firebase_uid, name, email, username, student_id, avatar_url, role, account_status
  )
  values (
    v_sub,
    coalesce(v_clean_name, ''),
    coalesce(v_jwt_email, ''),
    v_clean_username,
    v_clean_student_id,
    v_clean_avatar,
    'reporter',
    'Active'
  )
  returning * into v_profile;

  return v_profile;
end;
$$;

create or replace function public.submit_item(p_item jsonb, p_identity jsonb)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_sub text := public.current_firebase_uid();
  v_profile_id uuid := public.current_profile_id();
  v_item_id uuid;
  v_profile public.profiles%rowtype;
  v_title text := btrim(coalesce(p_item ->> 'title', ''));
  v_description text := coalesce(p_item ->> 'description', '');
  v_additional_details text := coalesce(p_item ->> 'additional_details', '');
  v_type text := p_item ->> 'type';
  v_latitude double precision := (p_item ->> 'latitude')::double precision;
  v_longitude double precision := (p_item ->> 'longitude')::double precision;
  v_image_key text := nullif(p_item ->> 'image_key', '');
  v_student_id_key text := nullif(p_identity ->> 'student_id_image_key', '');
  v_date_lost timestamptz := nullif(p_item ->> 'date_lost', '')::timestamptz;
begin
  if v_sub is null or v_profile_id is null or not public.can_submit_reports() then
    raise exception 'An active verified account is required to submit a report.';
  end if;
  if v_title = '' or char_length(v_title) > 120
      or char_length(v_description) > 2000
      or char_length(v_additional_details) > 2000
      or v_type not in ('lost', 'found')
      or v_latitude not between -90 and 90
      or v_longitude not between -180 and 180 then
    raise exception 'The report contains invalid fields.';
  end if;
  if v_image_key is not null and not exists (
    select 1 from storage.objects
    where bucket_id = 'report-images'
      and name = v_image_key
      and owner_id in (v_sub, v_profile_id::text)
  ) then
    raise exception 'The report image is not owned by this account.';
  end if;
  if v_student_id_key is not null and not exists (
    select 1 from storage.objects
    where bucket_id = 'student-id-images'
      and name = v_student_id_key
      and owner_id in (v_sub, v_profile_id::text)
  ) then
    raise exception 'The student ID image is not owned by this account.';
  end if;

  select * into v_profile from public.profiles where id = v_profile_id;
  insert into public.items (
    title, description, additional_details, category, type, is_lost,
    image_url, image_key, location_name, latitude, longitude,
    date_lost, user_id, user_name, approval_status
  )
  values (
    v_title,
    v_description,
    v_additional_details,
    coalesce(nullif(p_item ->> 'category', ''), 'Other'),
    v_type,
    v_type = 'lost',
    nullif(p_item ->> 'image_url', ''),
    v_image_key,
    coalesce(nullif(btrim(p_item ->> 'location_name'), ''), 'Campus'),
    v_latitude,
    v_longitude,
    coalesce(v_date_lost, now()),
    v_profile_id,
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
    v_profile_id,
    coalesce(p_identity ->> 'full_name', ''),
    coalesce(auth.jwt() ->> 'email', v_profile.email, ''),
    coalesce(p_identity ->> 'student_id_name', ''),
    nullif(p_identity ->> 'student_id_image_url', ''),
    v_student_id_key,
    'pending'
  );

  insert into public.moderation_events (item_id, actor_uid, action, changes)
  values (
    v_item_id,
    v_profile_id,
    'submit',
    jsonb_build_object('status', 'pending')
  );

  insert into public.notifications (user_id, item_id, title, message, type)
  values (
    v_profile_id,
    v_item_id,
    'Report Submitted',
    format(
      'Your report "%s" has been submitted and is awaiting administrator verification.',
      v_title
    ),
    'report_submitted'
  );

  update public.profiles
  set items_reported_count = items_reported_count + 1,
      updated_at = now()
  where id = v_profile_id;
  return v_item_id;
end;
$$;

create or replace function public.resubmit_item(p_item_id uuid, p_item jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_sub text := public.current_firebase_uid();
  v_profile_id uuid := public.current_profile_id();
  v_item public.items%rowtype;
  v_title text := btrim(coalesce(p_item ->> 'title', ''));
  v_description text := coalesce(p_item ->> 'description', '');
  v_additional_details text := coalesce(p_item ->> 'additional_details', '');
  v_latitude double precision := (p_item ->> 'latitude')::double precision;
  v_longitude double precision := (p_item ->> 'longitude')::double precision;
  v_image_key text := nullif(p_item ->> 'image_key', '');
  v_date_lost timestamptz := nullif(p_item ->> 'date_lost', '')::timestamptz;
begin
  if v_sub is null or v_profile_id is null then
    raise exception 'Sign in before resubmitting a report.';
  end if;
  select * into v_item from public.items where id = p_item_id for update;
  if not found or v_item.user_id <> v_profile_id then
    raise exception 'Report not found.';
  end if;
  if v_item.approval_status <> 'needs_revision' then
    raise exception 'Only reports marked as needing revision can be edited and resubmitted.';
  end if;
  if v_title = '' or char_length(v_title) > 120
      or char_length(v_description) > 2000
      or char_length(v_additional_details) > 2000
      or v_latitude not between -90 and 90
      or v_longitude not between -180 and 180 then
    raise exception 'The report contains invalid fields.';
  end if;
  if v_image_key is not null and not exists (
    select 1 from storage.objects
    where bucket_id = 'report-images'
      and name = v_image_key
      and owner_id in (v_sub, v_profile_id::text)
  ) then
    raise exception 'The report image is not owned by this account.';
  end if;

  update public.items
  set title = v_title,
      description = v_description,
      additional_details = v_additional_details,
      category = coalesce(nullif(p_item ->> 'category', ''), v_item.category),
      location_name = coalesce(nullif(btrim(p_item ->> 'location_name'), ''), v_item.location_name),
      latitude = v_latitude,
      longitude = v_longitude,
      date_lost = coalesce(v_date_lost, v_item.date_lost),
      image_url = coalesce(nullif(p_item ->> 'image_url', ''), v_item.image_url),
      image_key = coalesce(v_image_key, v_item.image_key),
      approval_status = 'pending',
      updated_at = now()
  where id = p_item_id;

  insert into public.moderation_events (item_id, actor_uid, action, changes)
  values (
    p_item_id,
    v_profile_id,
    'resubmit',
    jsonb_build_object('status', 'pending')
  );

  insert into public.notifications (user_id, item_id, title, message, type)
  values (
    v_profile_id,
    p_item_id,
    'Report Resubmitted',
    format('Your revised report "%s" has been resubmitted for verification.', v_title),
    'report_submitted'
  );
end;
$$;

create or replace function public.submit_claim(p_item_id uuid, p_ownership_details text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_profile_id uuid := public.current_profile_id();
  v_item public.items%rowtype;
  v_profile public.profiles%rowtype;
  v_claim_id uuid;
  v_details text := btrim(coalesce(p_ownership_details, ''));
begin
  if v_profile_id is null then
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
  if v_item.user_id = v_profile_id then
    raise exception 'You cannot submit a claim for your own report.';
  end if;
  select * into v_profile from public.profiles where id = v_profile_id;

  insert into public.claims (
    item_id, item_title, claimant_id, claimant_name, claimant_email,
    ownership_details, status
  )
  values (
    v_item.id,
    v_item.title,
    v_profile_id,
    coalesce(nullif(v_profile.name, ''), 'Community member'),
    coalesce(auth.jwt() ->> 'email', v_profile.email, ''),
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
  v_admin_profile_id uuid := public.current_profile_id();
  v_item public.items%rowtype;
  v_changes jsonb := '{}'::jsonb;
  v_reason text := nullif(btrim(p_reason), '');
  v_next_status text;
  v_notif_title text;
  v_notif_message text;
  v_notif_type text;
begin
  if v_admin_profile_id is null or not public.is_admin() then
    raise exception 'Administrator access is required.';
  end if;
  if p_action not in ('under_review', 'approve', 'reject', 'request_revision', 'edit', 'remove') then
    raise exception 'Unsupported moderation action.';
  end if;
  if p_action in ('reject', 'request_revision') and v_reason is null then
    raise exception 'Remarks or a reason are required for this action.';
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
        moderated_by = v_admin_profile_id,
        moderated_at = now(),
        reviewed_by = v_admin_profile_id,
        reviewed_at = now(),
        moderation_action = p_action,
        moderation_reason = v_reason,
        updated_at = now()
    where id = p_item_id;
  else
    v_next_status := case p_action
      when 'under_review' then 'under_review'
      when 'approve' then 'approved'
      when 'reject' then 'rejected'
      when 'request_revision' then 'needs_revision'
      else 'removed'
    end;
    v_changes := jsonb_build_object(
      'from_status', v_item.approval_status,
      'to_status', v_next_status
    );

    update public.items
    set approval_status = v_next_status,
        admin_remarks = case
          when p_action in ('reject', 'request_revision') then v_reason
          when p_action = 'approve' then null
          else admin_remarks
        end,
        reviewed_by = v_admin_profile_id,
        reviewed_at = now(),
        moderated_by = v_admin_profile_id,
        moderated_at = now(),
        moderation_action = p_action,
        moderation_reason = v_reason,
        updated_at = now()
    where id = p_item_id;

    if p_action = 'under_review' then
      v_notif_title := 'Report Under Review';
      v_notif_message := format('An administrator is now reviewing your report "%s".', v_item.title);
      v_notif_type := 'report_under_review';
    elsif p_action = 'approve' then
      v_notif_title := 'Report Approved';
      v_notif_message := format('Your report "%s" has been verified and is now publicly visible.', v_item.title);
      v_notif_type := 'report_approved';
    elsif p_action = 'reject' then
      v_notif_title := 'Report Rejected';
      v_notif_message := format('Your report "%s" was rejected. Reason: %s', v_item.title, v_reason);
      v_notif_type := 'report_rejected';
    elsif p_action = 'request_revision' then
      v_notif_title := 'Revision Requested';
      v_notif_message := format('Your report "%s" needs revision: %s', v_item.title, v_reason);
      v_notif_type := 'report_needs_revision';
    end if;

    if v_notif_title is not null then
      insert into public.notifications (user_id, item_id, title, message, type)
      values (v_item.user_id, p_item_id, v_notif_title, v_notif_message, v_notif_type);
    end if;
  end if;

  insert into public.moderation_events (item_id, actor_uid, action, changes, reason)
  values (p_item_id, v_admin_profile_id, p_action, v_changes, v_reason);
end;
$$;

-- RLS policies updated to resolve Firebase UID via current_profile_id()
drop policy if exists "Profiles visible to owner and admins" on public.profiles;
create policy "Profiles visible to owner and admins"
  on public.profiles for select to authenticated
  using (id = (select public.current_profile_id()) or (select public.is_admin()));

drop policy if exists "Profiles editable by owner and admins" on public.profiles;
create policy "Profiles editable by owner and admins"
  on public.profiles for update to authenticated
  using (id = (select public.current_profile_id()) or (select public.is_admin()))
  with check (id = (select public.current_profile_id()) or (select public.is_admin()));

drop policy if exists "Approved reports are public" on public.items;
create policy "Approved reports are public"
  on public.items for select to anon, authenticated
  using (
    approval_status = 'approved'
    or user_id = (select public.current_profile_id())
    or (select public.is_admin())
  );

drop policy if exists "Users submit their own reports" on public.items;
create policy "Users submit their own reports"
  on public.items for insert to authenticated
  with check (
    user_id = (select public.current_profile_id())
    and approval_status = 'pending'
    and (select public.can_submit_reports())
  );

drop policy if exists "Users revise own reports when requested" on public.items;
create policy "Users revise own reports when requested"
  on public.items for update to authenticated
  using (
    user_id = (select public.current_profile_id())
    and approval_status = 'needs_revision'
  )
  with check (
    user_id = (select public.current_profile_id())
    and approval_status = 'pending'
  );

drop policy if exists "Identity data visible to owner and admins" on public.identity_verifications;
create policy "Identity data visible to owner and admins"
  on public.identity_verifications for select to authenticated
  using (user_id = (select public.current_profile_id()) or (select public.is_admin()));

drop policy if exists "Claims visible to claimant and admins" on public.claims;
create policy "Claims visible to claimant and admins"
  on public.claims for select to authenticated
  using (claimant_id = (select public.current_profile_id()) or (select public.is_admin()));

drop policy if exists "Users read own notifications" on public.notifications;
create policy "Users read own notifications"
  on public.notifications for select to authenticated
  using (user_id = (select public.current_profile_id()) or (select public.is_admin()));

drop policy if exists "Users mark own notifications read" on public.notifications;
create policy "Users mark own notifications read"
  on public.notifications for update to authenticated
  using (user_id = (select public.current_profile_id()))
  with check (user_id = (select public.current_profile_id()));

revoke all on function public.current_firebase_uid() from public;
revoke all on function public.current_profile_id() from public;
revoke all on function public.sync_firebase_profile(text, text, text, text, text) from public;
grant execute on function public.current_firebase_uid() to authenticated;
grant execute on function public.current_profile_id() to authenticated;
grant execute on function public.sync_firebase_profile(text, text, text, text, text) to authenticated;
