-- Storefront location for the real shop.
--
-- `branches` had nowhere to keep coordinates, a map link or opening hours, so
-- neither the customer app nor the owner dashboard could show the shop's real
-- address. These columns are additive and nullable: existing queries keep
-- working (`select('*')` included) and no policy changes are needed, because
-- the table-level grants already cover columns added later.
--
-- The migration never creates a branch. It fills the storefront row that
-- already exists (slug 'main') and leaves the branch that carries the delivery
-- zones untouched, so delivery areas and fees are unaffected.

alter table public.branches
  add column if not exists latitude double precision,
  add column if not exists longitude double precision,
  add column if not exists map_url text,
  add column if not exists address_en text,
  add column if not exists opening_hours_ar text,
  add column if not exists opening_hours_en text;

comment on column public.branches.latitude is
  'WGS84 latitude used to build the Google Maps directions link.';
comment on column public.branches.longitude is
  'WGS84 longitude used to build the Google Maps directions link.';
comment on column public.branches.map_url is
  'Canonical Google Maps place link, shown by "view on map" and shared to customers.';
comment on column public.branches.address_en is
  'English street address; `address` stays the Arabic one.';
comment on column public.branches.opening_hours_ar is
  'Customer-facing opening hours, Arabic.';
comment on column public.branches.opening_hours_en is
  'Customer-facing opening hours, English.';

-- Seeded once: the guard keeps a later migration run from overwriting edits the
-- owner makes from the dashboard.
update public.branches
set
  name_ar = 'زهور الحب',
  name_en = 'Love Flowers',
  city = 'المنزلة',
  address = 'شارع العاشر من رمضان، المنزلة، الدقهلية، مصر',
  address_en = '10th of Ramadan Street, El Manzala, Dakahlia, Egypt',
  phone = '+201066190642',
  latitude = 31.1592506,
  longitude = 31.9308495,
  map_url = 'https://www.google.com/maps/place/%D8%B2%D9%87%D9%88%D8%B1+%D8%A7%D9%84%D8%AD%D8%A8%E2%80%AD/@31.1592506,31.9308495,17z/data=!4m14!1m7!3m6!1s0x14f9c784bcec7385:0xa46ce558763eafac!2z2LLZh9mI2LEg2KfZhNit2Kg!8m2!3d31.1592506!4d31.9308495!16s%2Fg%2F11ns1l6fcs!3m5!1s0x14f9c784bcec7385:0xa46ce558763eafac!8m2!3d31.1592506!4d31.9308495!16s%2Fg%2F11ns1l6fcs?entry=ttu&g_ep=EgoyMDI2MTIwMS4wIKXMDSoASAFQAw%3D%3D'
where slug = 'main'
  and latitude is null;

notify pgrst, 'reload schema';
