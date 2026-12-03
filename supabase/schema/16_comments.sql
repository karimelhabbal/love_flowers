-- Comments
-- Generated from the linked Supabase project by supabase/schema/dump_schema.js
-- Do not edit by hand: re-run the dump instead.

comment on column "public"."products"."cost_egp" is 'Internal unit cost in EGP. Admin-only; never expose in storefront queries.';
comment on column "public"."products"."barcode" is 'Optional unique supplier barcode for stock receiving.';
comment on column "public"."products"."freshness_days" is 'Expected vase-life / freshness window in days.';
