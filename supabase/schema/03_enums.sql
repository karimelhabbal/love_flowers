-- Enum types
-- Generated from the linked Supabase project by supabase/schema/dump_schema.js
-- Do not edit by hand: re-run the dump instead.

do $$
begin
  if not exists (select 1 from pg_type t join pg_namespace n on n.oid = t.typnamespace where n.nspname = 'public' and t.typname = 'order_status') then
    create type "public"."order_status" as enum ('pending', 'confirmed', 'preparing', 'ready', 'out_for_delivery', 'delivered', 'cancelled');
  end if;
end $$;

do $$
begin
  if not exists (select 1 from pg_type t join pg_namespace n on n.oid = t.typnamespace where n.nspname = 'public' and t.typname = 'payment_method') then
    create type "public"."payment_method" as enum ('cash_on_delivery', 'card', 'mobile_wallet');
  end if;
end $$;

do $$
begin
  if not exists (select 1 from pg_type t join pg_namespace n on n.oid = t.typnamespace where n.nspname = 'public' and t.typname = 'payment_status') then
    create type "public"."payment_status" as enum ('pending', 'paid', 'failed', 'refunded');
  end if;
end $$;

do $$
begin
  if not exists (select 1 from pg_type t join pg_namespace n on n.oid = t.typnamespace where n.nspname = 'public' and t.typname = 'product_type') then
    create type "public"."product_type" as enum ('bouquet', 'flower', 'gift', 'accessory');
  end if;
end $$;

do $$
begin
  if not exists (select 1 from pg_type t join pg_namespace n on n.oid = t.typnamespace where n.nspname = 'public' and t.typname = 'user_role') then
    create type "public"."user_role" as enum ('customer', 'admin');
  end if;
end $$;
