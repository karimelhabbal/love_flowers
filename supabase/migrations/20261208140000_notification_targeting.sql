-- Targeted manual notifications.
--
-- The original broadcast RPC only supported "customers" or "everyone".
-- Owners also need to message one user or a chosen group. The new RPC keeps
-- the admin check server-side and inserts one notification row per matching
-- profile; the existing insert trigger still fans each row out to FCM.
--
-- Audience values:
--   all       - every profile (admins included, matching the old toggle)
--   customers - every non-admin profile
--   admins    - admin profiles only
--   selected  - exactly the profile ids supplied in p_user_ids
--
-- The legacy admin_broadcast_notification(text,text,text,text,boolean) stays
-- as a wrapper so already-installed clients keep working during rollout.

begin;

create or replace function public.admin_send_notification(
  p_title_ar text,
  p_title_en text,
  p_body_ar text,
  p_body_en text,
  p_audience text default 'customers',
  p_user_ids uuid[] default null
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_audience text := lower(btrim(coalesce(p_audience, 'customers')));
  v_ids uuid[] := coalesce(p_user_ids, '{}'::uuid[]);
  v_count integer := 0;
begin
  if not (select private.is_admin()) then
    raise exception 'Admin only';
  end if;

  if coalesce(btrim(p_title_ar), '') = '' or coalesce(btrim(p_title_en), '') = ''
     or coalesce(btrim(p_body_ar), '') = '' or coalesce(btrim(p_body_en), '') = '' then
    raise exception 'Arabic and English title and body are required';
  end if;

  if length(p_title_ar) > 120 or length(p_title_en) > 120
     or length(p_body_ar) > 1000 or length(p_body_en) > 1000 then
    raise exception 'Message is too long';
  end if;

  if v_audience not in ('all', 'customers', 'admins', 'selected') then
    raise exception 'Invalid notification audience';
  end if;

  if v_audience = 'selected' and cardinality(v_ids) = 0 then
    raise exception 'Select at least one recipient';
  end if;

  insert into public.notifications
    (customer_id, title_ar, title_en, body_ar, body_en)
  select
    p.id,
    btrim(p_title_ar),
    btrim(p_title_en),
    btrim(p_body_ar),
    btrim(p_body_en)
  from public.profiles p
  where case v_audience
    when 'all' then true
    when 'customers' then coalesce(p.role, 'customer') <> 'admin'
    when 'admins' then p.role = 'admin'
    when 'selected' then p.id = any(v_ids)
    else false
  end;

  get diagnostics v_count = row_count;

  if v_count = 0 then
    raise exception 'No recipients matched';
  end if;

  return v_count;
end;
$$;

revoke all on function public.admin_send_notification(text, text, text, text, text, uuid[])
  from public, anon, authenticated;
grant execute on function public.admin_send_notification(text, text, text, text, text, uuid[])
  to authenticated;

-- Backwards-compatible wrapper for clients released before this migration.
create or replace function public.admin_broadcast_notification(
  p_title_ar text,
  p_title_en text,
  p_body_ar text,
  p_body_en text,
  p_customers_only boolean default true
)
returns integer
language sql
security definer
set search_path = ''
as $$
  select public.admin_send_notification(
    p_title_ar,
    p_title_en,
    p_body_ar,
    p_body_en,
    case when p_customers_only then 'customers' else 'all' end,
    null
  );
$$;

revoke all on function public.admin_broadcast_notification(text, text, text, text, boolean)
  from public, anon, authenticated;
grant execute on function public.admin_broadcast_notification(text, text, text, text, boolean)
  to authenticated;

notify pgrst, 'reload schema';

commit;
