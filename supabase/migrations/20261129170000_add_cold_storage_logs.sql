-- Operational cold-room readings entered by florists/staff.
-- Admin-only in both directions; customers never see internal storage data.

create table if not exists public.cold_storage_logs (
  id uuid primary key default gen_random_uuid(),
  branch_id uuid references public.branches(id) on delete set null,
  temperature_c numeric(5, 2) not null
    check (temperature_c between -30 and 30),
  humidity_percent integer
    check (humidity_percent is null or humidity_percent between 0 and 100),
  note text not null default '',
  recorded_by uuid default auth.uid()
    references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);

alter table public.cold_storage_logs enable row level security;

revoke all on public.cold_storage_logs from anon;
grant select, insert on public.cold_storage_logs to authenticated;

drop policy if exists cold_storage_logs_admin_read on public.cold_storage_logs;
create policy cold_storage_logs_admin_read
  on public.cold_storage_logs
  for select
  to authenticated
  using ((select private.is_admin()));

drop policy if exists cold_storage_logs_admin_insert on public.cold_storage_logs;
create policy cold_storage_logs_admin_insert
  on public.cold_storage_logs
  for insert
  to authenticated
  with check ((select private.is_admin()));

create index if not exists cold_storage_logs_created_at_idx
  on public.cold_storage_logs (created_at desc);

comment on table public.cold_storage_logs is
  'Admin-entered cold room temperature/humidity readings.';
