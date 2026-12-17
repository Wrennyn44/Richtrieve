-- Lost Item Report Admin Approval & Verification Workflow
-- Reuses public.items, public.moderation_events, and public.profiles.
-- Adds review metadata, notifications table, resubmit_item RPC, and updated moderate_item RPC.

alter table public.items
  add column if not exists date_lost timestamptz,
  add column if not exists additional_details text not null default '',
  add column if not exists admin_remarks text,
  add column if not exists reviewed_by uuid references public.profiles (id),
  add column if not exists reviewed_at timestamptz;

alter table public.items
  drop constraint if exists items_approval_status_check;

alter table public.items
  add constraint items_approval_status_check
  check (
    approval_status in (
      'pending',
      'under_review',
      'approved',
      'rejected',
      'needs_revision',
      'removed'
    )
  );

alter table public.moderation_events
  drop constraint if exists moderation_events_action_check;

alter table public.moderation_events
  add constraint moderation_events_action_check
  check (
    action in (
      'submit',
      'under_review',
      'approve',
      'reject',
      'request_revision',
      'resubmit',
      'edit',
      'remove'
    )
  );

create index if not exists items_approval_status_idx
  on public.items (approval_status, reported_at desc);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  item_id uuid references public.items (id) on delete set null,
  title text not null,
  message text not null,
  type text not null default 'report_status'
    check (
      type in (
        'report_submitted',
        'report_under_review',
        'report_approved',
        'report_rejected',
        'report_needs_revision',
        'report_status'
      )
    ),
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists notifications_user_created_idx
  on public.notifications (user_id, created_at desc);

alter table public.notifications enable row level security;

drop policy if exists "Users read own notifications" on public.notifications;
create policy "Users read own notifications"
  on public.notifications for select to authenticated
  using (user_id = (select auth.uid()) or (select public.is_admin()));

drop policy if exists "Users mark own notifications read" on public.notifications;
create policy "Users mark own notifications read"
  on public.notifications for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

revoke all on public.notifications from anon, authenticated;
grant select on public.notifications to authenticated;
grant update (is_read) on public.notifications to authenticated;

drop policy if exists "Users revise own reports when requested" on public.items;
create policy "Users revise own reports when requested"
  on public.items for update to authenticated
  using (
    user_id = (select auth.uid())
    and approval_status = 'needs_revision'
  )
  with check (
    user_id = (select auth.uid())
    and approval_status = 'pending'
  );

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
  v_additional_details text := coalesce(p_item ->> 'additional_details', '');
  v_type text := p_item ->> 'type';
  v_latitude double precision := (p_item ->> 'latitude')::double precision;
  v_longitude double precision := (p_item ->> 'longitude')::double precision;
  v_image_key text := nullif(p_item ->> 'image_key', '');
  v_student_id_key text := nullif(p_identity ->> 'student_id_image_key', '');
  v_date_lost timestamptz := nullif(p_item ->> 'date_lost', '')::timestamptz;
begin
  if v_user_id is null or not public.can_submit_reports() then
    raise exception 'An active account is required to submit a report.';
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

  insert into public.moderation_events (item_id, actor_uid, action, changes)
  values (
    v_item_id,
    v_user_id,
    'submit',
    jsonb_build_object('status', 'pending')
  );

  insert into public.notifications (user_id, item_id, title, message, type)
  values (
    v_user_id,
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
  where id = v_user_id;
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
  v_user_id uuid := auth.uid();
  v_item public.items%rowtype;
  v_title text := btrim(coalesce(p_item ->> 'title', ''));
  v_description text := coalesce(p_item ->> 'description', '');
  v_additional_details text := coalesce(p_item ->> 'additional_details', '');
  v_latitude double precision := (p_item ->> 'latitude')::double precision;
  v_longitude double precision := (p_item ->> 'longitude')::double precision;
  v_image_key text := nullif(p_item ->> 'image_key', '');
  v_date_lost timestamptz := nullif(p_item ->> 'date_lost', '')::timestamptz;
begin
  if v_user_id is null then
    raise exception 'Sign in before resubmitting a report.';
  end if;
  select * into v_item from public.items where id = p_item_id for update;
  if not found or v_item.user_id <> v_user_id then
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
      and owner_id = v_user_id::text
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
    v_user_id,
    'resubmit',
    jsonb_build_object('status', 'pending')
  );

  insert into public.notifications (user_id, item_id, title, message, type)
  values (
    v_user_id,
    p_item_id,
    'Report Resubmitted',
    format('Your revised report "%s" has been resubmitted for verification.', v_title),
    'report_submitted'
  );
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
  v_next_status text;
  v_notif_title text;
  v_notif_message text;
  v_notif_type text;
begin
  if not public.is_admin() then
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
        moderated_by = auth.uid(),
        moderated_at = now(),
        reviewed_by = auth.uid(),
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
        reviewed_by = auth.uid(),
        reviewed_at = now(),
        moderated_by = auth.uid(),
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
  values (p_item_id, auth.uid(), p_action, v_changes, v_reason);
end;
$$;

revoke all on function public.resubmit_item(uuid, jsonb) from public;
grant execute on function public.resubmit_item(uuid, jsonb) to authenticated;
