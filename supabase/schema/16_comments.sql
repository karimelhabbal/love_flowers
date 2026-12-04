-- Comments
-- Generated from the linked Supabase project by supabase/schema/dump_schema.js
-- Do not edit by hand: re-run the dump instead.

comment on column "public"."branches"."latitude" is 'WGS84 latitude used to build the Google Maps directions link.';
comment on column "public"."branches"."longitude" is 'WGS84 longitude used to build the Google Maps directions link.';
comment on column "public"."branches"."map_url" is 'Canonical Google Maps place link, shown by "view on map" and shared to customers.';
comment on column "public"."branches"."address_en" is 'English street address; `address` stays the Arabic one.';
comment on column "public"."branches"."opening_hours_ar" is 'Customer-facing opening hours, Arabic.';
comment on column "public"."branches"."opening_hours_en" is 'Customer-facing opening hours, English.';
comment on column "public"."products"."cost_egp" is 'Internal unit cost in EGP. Admin-only; never expose in storefront queries.';
comment on column "public"."products"."barcode" is 'Optional unique supplier barcode for stock receiving.';
comment on column "public"."products"."freshness_days" is 'Expected vase-life / freshness window in days.';
