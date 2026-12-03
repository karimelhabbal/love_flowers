-- Per-device FCM registration tokens, owned by the signed-in customer.
-- The Edge Function uses the service role to read tokens for a customer.

create table if not exists public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  token text not null unique,
  platform text not null default 'android',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists device_tokens_user_idx
  on public.device_tokens (user_id);

alter table public.device_tokens enable row level security;
revoke all on public.device_tokens from anon;
grant select, insert, update, delete on public.device_tokens to authenticated;

drop policy if exists device_tokens_owner_select on public.device_tokens;
create policy device_tokens_owner_select
  on public.device_tokens for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists device_tokens_owner_insert on public.device_tokens;
create policy device_tokens_owner_insert
  on public.device_tokens for insert to authenticated
  with check (user_id = (select auth.uid()));

drop policy if exists device_tokens_owner_update on public.device_tokens;
create policy device_tokens_owner_update
  on public.device_tokens for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists device_tokens_owner_delete on public.device_tokens;
create policy device_tokens_owner_delete
  on public.device_tokens for delete to authenticated
  using (user_id = (select auth.uid()));

create or replace function public.register_device_token(
  p_token text,
  p_platform text default 'android'
) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;
  insert into public.device_tokens (user_id, token, platform)
  values (auth.uid(), p_token, p_platform)
  on conflict (token) do update
    set user_id = auth.uid(),
        platform = excluded.platform,
        updated_at = now();
end;
$$;

revoke all on function public.register_device_token(text, text) from public, anon;
grant execute on function public.register_device_token(text, text) to authenticated;
