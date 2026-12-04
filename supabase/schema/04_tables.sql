-- Tables
-- Generated from the linked Supabase project by supabase/schema/dump_schema.js
-- Column order, defaults, identity and generated columns as stored.
-- Do not edit by hand: re-run the dump instead.

create table if not exists "public"."branch_flower_inventory" (
  "id" uuid default gen_random_uuid() not null,
  "branch_id" uuid not null,
  "flower_type_id" uuid not null,
  "quantity" integer default 0 not null,
  "reserved_quantity" integer default 0 not null,
  "updated_at" timestamp with time zone default now() not null
);

create table if not exists "public"."branches" (
  "id" uuid default gen_random_uuid() not null,
  "name_ar" text not null,
  "name_en" text not null,
  "slug" text not null,
  "city" text,
  "address" text,
  "phone" text,
  "is_default" boolean default false not null,
  "is_active" boolean default true not null,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null,
  "latitude" double precision,
  "longitude" double precision,
  "map_url" text,
  "address_en" text,
  "opening_hours_ar" text,
  "opening_hours_en" text
);

create table if not exists "public"."cart_item_addons" (
  "id" uuid default gen_random_uuid() not null,
  "cart_item_id" uuid not null,
  "addon_variant_id" uuid not null,
  "quantity" integer default 1 not null,
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."cart_item_flowers" (
  "id" uuid default gen_random_uuid() not null,
  "cart_item_id" uuid not null,
  "flower_type_id" uuid not null,
  "quantity" integer not null,
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."cart_item_options" (
  "id" uuid default gen_random_uuid() not null,
  "cart_item_id" uuid not null,
  "option_id" uuid not null,
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."cart_items" (
  "id" uuid default gen_random_uuid() not null,
  "cart_id" uuid not null,
  "product_id" uuid not null,
  "variant_id" uuid not null,
  "quantity" integer default 1 not null,
  "gift_message" text,
  "gift_wrap" boolean default false not null,
  "hide_price" boolean default false not null,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null
);

create table if not exists "public"."carts" (
  "id" uuid default gen_random_uuid() not null,
  "customer_id" uuid not null,
  "branch_id" uuid not null,
  "is_active" boolean default true not null,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null
);

create table if not exists "public"."categories" (
  "id" uuid default gen_random_uuid() not null,
  "parent_id" uuid,
  "name_ar" text not null,
  "name_en" text not null,
  "slug" text not null,
  "description_ar" text,
  "description_en" text,
  "image_path" text,
  "sort_order" integer default 0 not null,
  "is_active" boolean default true not null,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null
);

create table if not exists "public"."cold_storage_logs" (
  "id" uuid default gen_random_uuid() not null,
  "branch_id" uuid,
  "temperature_c" numeric(5,2) not null,
  "humidity_percent" integer,
  "note" text default ''::text not null,
  "recorded_by" uuid default auth.uid(),
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."customer_addresses" (
  "id" uuid default gen_random_uuid() not null,
  "customer_id" uuid not null,
  "zone_id" uuid,
  "label" text default 'Home'::text not null,
  "recipient_name" text not null,
  "recipient_phone" text not null,
  "city" text not null,
  "district" text not null,
  "street" text not null,
  "building" text,
  "floor" text,
  "apartment" text,
  "landmark" text,
  "delivery_notes" text,
  "latitude" double precision,
  "longitude" double precision,
  "is_default" boolean default false not null,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null
);

create table if not exists "public"."delivery_zones" (
  "id" uuid default gen_random_uuid() not null,
  "branch_id" uuid not null,
  "name_ar" text not null,
  "name_en" text not null,
  "delivery_fee_egp" numeric(12,2) default 0 not null,
  "minimum_order_egp" numeric(12,2) default 0 not null,
  "estimated_delivery_minutes" integer,
  "is_active" boolean default true not null,
  "sort_order" integer default 0 not null,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null
);

create table if not exists "public"."device_tokens" (
  "id" uuid default gen_random_uuid() not null,
  "user_id" uuid not null,
  "token" text not null,
  "platform" text default 'android'::text not null,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null
);

create table if not exists "public"."favorites" (
  "id" uuid default gen_random_uuid() not null,
  "customer_id" uuid not null,
  "product_id" uuid not null,
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."flower_types" (
  "id" uuid default gen_random_uuid() not null,
  "name_ar" text not null,
  "name_en" text not null,
  "slug" text not null,
  "base_price_egp" numeric(12,2) default 0 not null,
  "image_path" text,
  "is_active" boolean default true not null,
  "sort_order" integer default 0 not null,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null
);

create table if not exists "public"."inventory" (
  "id" uuid default gen_random_uuid() not null,
  "branch_id" uuid not null,
  "variant_id" uuid not null,
  "quantity" integer default 0 not null,
  "reserved_quantity" integer default 0 not null,
  "updated_at" timestamp with time zone default now() not null
);

create table if not exists "public"."notification_deliveries" (
  "notification_id" uuid not null,
  "token" text not null,
  "sent_at" timestamp with time zone default now() not null
);

create table if not exists "public"."notifications" (
  "id" uuid default gen_random_uuid() not null,
  "customer_id" uuid not null,
  "title_ar" text default ''::text not null,
  "title_en" text default ''::text not null,
  "body_ar" text default ''::text not null,
  "body_en" text default ''::text not null,
  "is_read" boolean default false not null,
  "order_id" uuid,
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."order_inventory_reservations" (
  "id" uuid default gen_random_uuid() not null,
  "order_id" uuid not null,
  "inventory_id" uuid,
  "flower_inventory_id" uuid,
  "quantity" integer not null,
  "released_at" timestamp with time zone,
  "consumed_at" timestamp with time zone,
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."order_item_addons" (
  "id" uuid default gen_random_uuid() not null,
  "order_item_id" uuid not null,
  "addon_name_ar" text not null,
  "addon_name_en" text not null,
  "quantity" integer not null,
  "unit_price_egp" numeric(12,2) not null,
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."order_item_flowers" (
  "id" uuid default gen_random_uuid() not null,
  "order_item_id" uuid not null,
  "flower_name_ar" text not null,
  "flower_name_en" text not null,
  "quantity" integer not null,
  "unit_price_egp" numeric(12,2) not null,
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."order_item_options" (
  "id" uuid default gen_random_uuid() not null,
  "order_item_id" uuid not null,
  "option_name_ar" text not null,
  "option_name_en" text not null,
  "price_delta_egp" numeric(12,2) default 0 not null,
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."order_items" (
  "id" uuid default gen_random_uuid() not null,
  "order_id" uuid not null,
  "product_id" uuid,
  "variant_id" uuid,
  "product_name_ar" text not null,
  "product_name_en" text not null,
  "variant_name_ar" text,
  "variant_name_en" text,
  "sku" text,
  "unit_price_egp" numeric(12,2) not null,
  "quantity" integer not null,
  "line_total_egp" numeric(12,2) not null,
  "gift_message" text,
  "gift_wrap" boolean default false not null,
  "hide_price" boolean default false not null,
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."order_status_history" (
  "id" uuid default gen_random_uuid() not null,
  "order_id" uuid not null,
  "old_status" order_status,
  "new_status" order_status not null,
  "changed_by" uuid,
  "note" text,
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."orders" (
  "id" uuid default gen_random_uuid() not null,
  "order_number" text default ('LF-'::text || upper(substr(replace((gen_random_uuid())::text, '-'::text, ''::text), 1, 12))) not null,
  "customer_id" uuid not null,
  "branch_id" uuid not null,
  "address_id" uuid,
  "status" order_status default 'pending'::order_status not null,
  "payment_method" payment_method default 'cash_on_delivery'::payment_method not null,
  "payment_status" payment_status default 'pending'::payment_status not null,
  "subtotal_egp" numeric(12,2) not null,
  "delivery_fee_egp" numeric(12,2) default 0 not null,
  "discount_egp" numeric(12,2) default 0 not null,
  "total_egp" numeric(12,2) not null,
  "recipient_name" text not null,
  "recipient_phone" text not null,
  "delivery_city" text not null,
  "delivery_district" text not null,
  "delivery_street" text not null,
  "delivery_building" text,
  "delivery_floor" text,
  "delivery_apartment" text,
  "delivery_landmark" text,
  "delivery_notes" text,
  "delivery_date" date,
  "delivery_time_slot" text,
  "gift_message" text,
  "gift_wrap" boolean default false not null,
  "hide_price" boolean default false not null,
  "customer_notes" text,
  "cancellation_reason" text,
  "payment_provider" text,
  "payment_reference" text,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null,
  "checkout_key" uuid,
  "fulfillment_type" text default 'delivery'::text not null,
  "pickup_branch_id" uuid
);

create table if not exists "public"."product_addons" (
  "id" uuid default gen_random_uuid() not null,
  "product_id" uuid not null,
  "addon_variant_id" uuid not null,
  "price_override_egp" numeric(12,2),
  "max_quantity" integer default 1 not null,
  "sort_order" integer default 0 not null,
  "is_active" boolean default true not null
);

create table if not exists "public"."product_components" (
  "id" uuid default gen_random_uuid() not null,
  "product_id" uuid not null,
  "flower_type_id" uuid not null,
  "quantity_per_unit" integer not null,
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."product_flower_options" (
  "id" uuid default gen_random_uuid() not null,
  "product_id" uuid not null,
  "flower_type_id" uuid not null,
  "price_override_egp" numeric(12,2),
  "min_quantity" integer default 0 not null,
  "max_quantity" integer default 20 not null,
  "sort_order" integer default 0 not null,
  "is_active" boolean default true not null
);

create table if not exists "public"."product_images" (
  "id" uuid default gen_random_uuid() not null,
  "product_id" uuid not null,
  "storage_path" text not null,
  "alt_text_ar" text,
  "alt_text_en" text,
  "sort_order" integer default 0 not null,
  "is_primary" boolean default false not null,
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."product_option_groups" (
  "id" uuid default gen_random_uuid() not null,
  "product_id" uuid not null,
  "name_ar" text not null,
  "name_en" text not null,
  "selection_type" text default 'single'::text not null,
  "is_required" boolean default false not null,
  "min_selections" integer default 0 not null,
  "max_selections" integer default 1 not null,
  "sort_order" integer default 0 not null,
  "is_active" boolean default true not null,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null
);

create table if not exists "public"."product_options" (
  "id" uuid default gen_random_uuid() not null,
  "group_id" uuid not null,
  "name_ar" text not null,
  "name_en" text not null,
  "price_delta_egp" numeric(12,2) default 0 not null,
  "sort_order" integer default 0 not null,
  "is_active" boolean default true not null,
  "created_at" timestamp with time zone default now() not null
);

create table if not exists "public"."product_variants" (
  "id" uuid default gen_random_uuid() not null,
  "product_id" uuid not null,
  "sku" text,
  "name_ar" text not null,
  "name_en" text not null,
  "price_egp" numeric(12,2) not null,
  "compare_at_price_egp" numeric(12,2),
  "is_default" boolean default false not null,
  "is_active" boolean default true not null,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null
);

create table if not exists "public"."products" (
  "id" uuid default gen_random_uuid() not null,
  "category_id" uuid,
  "name_ar" text not null,
  "name_en" text not null,
  "slug" text not null,
  "description_ar" text,
  "description_en" text,
  "product_type" product_type not null,
  "is_featured" boolean default false not null,
  "is_active" boolean default false not null,
  "sort_order" integer default 0 not null,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null,
  "allow_customization" boolean default false not null,
  "cost_egp" numeric(12,2),
  "barcode" text,
  "freshness_days" integer
);

create table if not exists "public"."profiles" (
  "id" uuid not null,
  "full_name" text,
  "phone" text,
  "avatar_url" text,
  "role" user_role default 'customer'::user_role not null,
  "created_at" timestamp with time zone default now() not null,
  "updated_at" timestamp with time zone default now() not null
);
