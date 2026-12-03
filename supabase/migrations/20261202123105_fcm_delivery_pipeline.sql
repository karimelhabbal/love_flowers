-- Server-side FCM delivery pipeline.
-- Secrets (service account + webhook secret) live in Supabase Vault and are
-- read only by the send-push Edge Function (service_role) and this trigger.
-- Never hard-code or commit either secret.

create extension if not exists pg_net with schema extensions;

create table if not exists public.notification_deliveries (
  notification_id uuid not null references public.notifications(id) on delete cascade,
  token text not null,
  sent_at timestamptz not null default now(),
  primary key (notification_id, token)
);

alter table public.notification_deliveries enable row level security;
revoke all on public.notification_deliveries from anon, authenticated;
grant select, insert, update, delete on public.notification_deliveries to service_role;

create or replace function public.get_fcm_secret(p_name text)
returns text
language sql
security definer
set search_path = ''
as $$
  select decrypted_secret from vault.decrypted_secrets where name = p_name limit 1;
$$;

revoke all on function public.get_fcm_secret(text) from public, anon, authenticated;
grant execute on function public.get_fcm_secret(text) to service_role;

create or replace function public.dispatch_fcm_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_secret text;
begin
  select decrypted_secret into v_secret
  from vault.decrypted_secrets
  where name = 'fcm_webhook_secret'
  limit 1;

  perform net.http_post(
    url := 'https://kdkgkkoscqexgegrukez.supabase.co/functions/v1/send-push',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-webhook-secret', coalesce(v_secret, '')
    ),
    body := jsonb_build_object('record', to_jsonb(new)),
    timeout_milliseconds := 15000
  );
  return new;
end;
$$;

drop trigger if exists trg_dispatch_fcm_push on public.notifications;
create trigger trg_dispatch_fcm_push
  after insert on public.notifications
  for each row execute function public.dispatch_fcm_push();
