-- Additive catalogue fields used by the admin product form.
-- Existing RLS on public.products (products_admin_all via private.is_admin())
-- already covers reads and writes for these columns.

alter table public.products
  add column if not exists cost_egp numeric(12, 2),
  add column if not exists barcode text,
  add column if not exists freshness_days integer;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.products'::regclass
      and conname = 'products_cost_nonnegative'
  ) then
    alter table public.products
      add constraint products_cost_nonnegative
      check (cost_egp is null or cost_egp >= 0) not valid;
  end if;

  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.products'::regclass
      and conname = 'products_freshness_positive'
  ) then
    alter table public.products
      add constraint products_freshness_positive
      check (freshness_days is null or freshness_days > 0) not valid;
  end if;
end $$;

alter table public.products validate constraint products_cost_nonnegative;
alter table public.products validate constraint products_freshness_positive;

create unique index if not exists products_barcode_key
  on public.products (barcode)
  where barcode is not null;

comment on column public.products.cost_egp is
  'Internal unit cost in EGP. Admin-only; never expose in storefront queries.';
comment on column public.products.barcode is
  'Optional unique supplier barcode for stock receiving.';
comment on column public.products.freshness_days is
  'Expected vase-life / freshness window in days.';
