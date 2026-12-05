-- Editable storefront settings used by checkout and the storefront card.
-- One row only; public read, admin write.

create table if not exists public.store_settings (
  id smallint primary key default 1,
  delivery_slots jsonb not null default '["18:00-21:00","20:30-23:30","09:00-12:00"]'::jsonb,
  cod_note_ar text not null default 'الدفع عند الاستلام فقط.',
  cod_note_en text not null default 'Cash on delivery only.',
  freshness_guarantee_days integer not null default 7,
  updated_at timestamptz not null default now(),
  constraint store_settings_single_row check (id = 1)
);

alter table public.store_settings enable row level security;
revoke all on public.store_settings from anon;
grant select on public.store_settings to anon, authenticated;
grant insert, update, delete on public.store_settings to authenticated;
grant all on public.store_settings to service_role;

drop policy if exists store_settings_public_read on public.store_settings;
create policy store_settings_public_read
  on public.store_settings for select
  to anon, authenticated
  using (true);

drop policy if exists store_settings_admin_write on public.store_settings;
create policy store_settings_admin_write
  on public.store_settings for all
  to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));

insert into public.store_settings (id) values (1) on conflict (id) do nothing;
