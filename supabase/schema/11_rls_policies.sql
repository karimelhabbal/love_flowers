-- Row level security
-- Generated from the linked Supabase project by supabase/schema/dump_schema.js
-- RLS flags followed by every policy, permissive/restrictive and per command.
-- Do not edit by hand: re-run the dump instead.

alter table "public"."branch_flower_inventory" enable row level security;
alter table "public"."branches" enable row level security;
alter table "public"."cart_item_addons" enable row level security;
alter table "public"."cart_item_flowers" enable row level security;
alter table "public"."cart_item_options" enable row level security;
alter table "public"."cart_items" enable row level security;
alter table "public"."carts" enable row level security;
alter table "public"."categories" enable row level security;
alter table "public"."cold_storage_logs" enable row level security;
alter table "public"."customer_addresses" enable row level security;
alter table "public"."delivery_zones" enable row level security;
alter table "public"."device_tokens" enable row level security;
alter table "public"."favorites" enable row level security;
alter table "public"."flower_types" enable row level security;
alter table "public"."inventory" enable row level security;
alter table "public"."notification_deliveries" enable row level security;
alter table "public"."notifications" enable row level security;
alter table "public"."order_inventory_reservations" enable row level security;
alter table "public"."order_item_addons" enable row level security;
alter table "public"."order_item_flowers" enable row level security;
alter table "public"."order_item_options" enable row level security;
alter table "public"."order_items" enable row level security;
alter table "public"."order_status_history" enable row level security;
alter table "public"."orders" enable row level security;
alter table "public"."product_addons" enable row level security;
alter table "public"."product_components" enable row level security;
alter table "public"."product_flower_options" enable row level security;
alter table "public"."product_images" enable row level security;
alter table "public"."product_option_groups" enable row level security;
alter table "public"."product_options" enable row level security;
alter table "public"."product_variants" enable row level security;
alter table "public"."products" enable row level security;
alter table "public"."profiles" enable row level security;

create policy "branch_flower_inventory_admin_all" on "public"."branch_flower_inventory" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "branch_flower_inventory_read_active" on "public"."branch_flower_inventory" as permissive for select to "anon", "authenticated" using (((EXISTS ( SELECT 1
   FROM branches b
  WHERE ((b.id = branch_flower_inventory.branch_id) AND b.is_active))) AND (EXISTS ( SELECT 1
   FROM flower_types f
  WHERE ((f.id = branch_flower_inventory.flower_type_id) AND f.is_active)))));
create policy "branches_admin_all" on "public"."branches" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "branches_read_active" on "public"."branches" as permissive for select to "anon", "authenticated" using ((is_active = true));
create policy "cart_addons_admin_all" on "public"."cart_item_addons" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "cart_addons_delete_own" on "public"."cart_item_addons" as permissive for delete to "authenticated" using ((EXISTS ( SELECT 1
   FROM (cart_items i
     JOIN carts c ON ((c.id = i.cart_id)))
  WHERE ((i.id = cart_item_addons.cart_item_id) AND (c.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "cart_addons_insert_own" on "public"."cart_item_addons" as permissive for insert to "authenticated" with check ((EXISTS ( SELECT 1
   FROM (cart_items i
     JOIN carts c ON ((c.id = i.cart_id)))
  WHERE ((i.id = cart_item_addons.cart_item_id) AND (c.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "cart_addons_read_own" on "public"."cart_item_addons" as permissive for select to "authenticated" using ((EXISTS ( SELECT 1
   FROM (cart_items i
     JOIN carts c ON ((c.id = i.cart_id)))
  WHERE ((i.id = cart_item_addons.cart_item_id) AND (c.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "cart_flowers_admin_all" on "public"."cart_item_flowers" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "cart_flowers_delete_own" on "public"."cart_item_flowers" as permissive for delete to "authenticated" using ((EXISTS ( SELECT 1
   FROM (cart_items i
     JOIN carts c ON ((c.id = i.cart_id)))
  WHERE ((i.id = cart_item_flowers.cart_item_id) AND (c.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "cart_flowers_insert_own" on "public"."cart_item_flowers" as permissive for insert to "authenticated" with check ((EXISTS ( SELECT 1
   FROM (cart_items i
     JOIN carts c ON ((c.id = i.cart_id)))
  WHERE ((i.id = cart_item_flowers.cart_item_id) AND (c.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "cart_flowers_read_own" on "public"."cart_item_flowers" as permissive for select to "authenticated" using ((EXISTS ( SELECT 1
   FROM (cart_items i
     JOIN carts c ON ((c.id = i.cart_id)))
  WHERE ((i.id = cart_item_flowers.cart_item_id) AND (c.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "cart_options_admin_all" on "public"."cart_item_options" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "cart_options_delete_own" on "public"."cart_item_options" as permissive for delete to "authenticated" using ((EXISTS ( SELECT 1
   FROM (cart_items i
     JOIN carts c ON ((c.id = i.cart_id)))
  WHERE ((i.id = cart_item_options.cart_item_id) AND (c.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "cart_options_insert_own" on "public"."cart_item_options" as permissive for insert to "authenticated" with check ((EXISTS ( SELECT 1
   FROM (cart_items i
     JOIN carts c ON ((c.id = i.cart_id)))
  WHERE ((i.id = cart_item_options.cart_item_id) AND (c.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "cart_options_read_own" on "public"."cart_item_options" as permissive for select to "authenticated" using ((EXISTS ( SELECT 1
   FROM (cart_items i
     JOIN carts c ON ((c.id = i.cart_id)))
  WHERE ((i.id = cart_item_options.cart_item_id) AND (c.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "cart_items_admin_all" on "public"."cart_items" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "cart_items_delete_own" on "public"."cart_items" as permissive for delete to "authenticated" using ((EXISTS ( SELECT 1
   FROM carts c
  WHERE ((c.id = cart_items.cart_id) AND (c.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "cart_items_insert_own" on "public"."cart_items" as permissive for insert to "authenticated" with check ((EXISTS ( SELECT 1
   FROM carts c
  WHERE ((c.id = cart_items.cart_id) AND (c.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "cart_items_read_own" on "public"."cart_items" as permissive for select to "authenticated" using ((EXISTS ( SELECT 1
   FROM carts c
  WHERE ((c.id = cart_items.cart_id) AND (c.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "cart_items_update_own" on "public"."cart_items" as permissive for update to "authenticated" using ((EXISTS ( SELECT 1
   FROM carts c
  WHERE ((c.id = cart_items.cart_id) AND (c.customer_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM carts c
  WHERE ((c.id = cart_items.cart_id) AND (c.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "carts_admin_all" on "public"."carts" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "carts_delete_own" on "public"."carts" as permissive for delete to "authenticated" using ((customer_id = ( SELECT auth.uid() AS uid)));
create policy "carts_insert_own" on "public"."carts" as permissive for insert to "authenticated" with check ((customer_id = ( SELECT auth.uid() AS uid)));
create policy "carts_read_own" on "public"."carts" as permissive for select to "authenticated" using ((customer_id = ( SELECT auth.uid() AS uid)));
create policy "carts_update_own" on "public"."carts" as permissive for update to "authenticated" using ((customer_id = ( SELECT auth.uid() AS uid))) with check ((customer_id = ( SELECT auth.uid() AS uid)));
create policy "categories_admin_all" on "public"."categories" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "categories_read_active" on "public"."categories" as permissive for select to "anon", "authenticated" using ((is_active = true));
create policy "cold_storage_logs_admin_insert" on "public"."cold_storage_logs" as permissive for insert to "authenticated" with check (( SELECT private.is_admin() AS is_admin));
create policy "cold_storage_logs_admin_read" on "public"."cold_storage_logs" as permissive for select to "authenticated" using (( SELECT private.is_admin() AS is_admin));
create policy "addresses_admin_all" on "public"."customer_addresses" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "addresses_delete_own" on "public"."customer_addresses" as permissive for delete to "authenticated" using ((customer_id = ( SELECT auth.uid() AS uid)));
create policy "addresses_insert_own" on "public"."customer_addresses" as permissive for insert to "authenticated" with check ((customer_id = ( SELECT auth.uid() AS uid)));
create policy "addresses_read_own" on "public"."customer_addresses" as permissive for select to "authenticated" using ((customer_id = ( SELECT auth.uid() AS uid)));
create policy "addresses_update_own" on "public"."customer_addresses" as permissive for update to "authenticated" using ((customer_id = ( SELECT auth.uid() AS uid))) with check ((customer_id = ( SELECT auth.uid() AS uid)));
create policy "delivery_zones_admin_all" on "public"."delivery_zones" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "delivery_zones_read_active" on "public"."delivery_zones" as permissive for select to "anon", "authenticated" using ((is_active = true));
create policy "device_tokens_owner_delete" on "public"."device_tokens" as permissive for delete to "authenticated" using ((user_id = ( SELECT auth.uid() AS uid)));
create policy "device_tokens_owner_insert" on "public"."device_tokens" as permissive for insert to "authenticated" with check ((user_id = ( SELECT auth.uid() AS uid)));
create policy "device_tokens_owner_select" on "public"."device_tokens" as permissive for select to "authenticated" using ((user_id = ( SELECT auth.uid() AS uid)));
create policy "device_tokens_owner_update" on "public"."device_tokens" as permissive for update to "authenticated" using ((user_id = ( SELECT auth.uid() AS uid))) with check ((user_id = ( SELECT auth.uid() AS uid)));
create policy "favorites_admin_all" on "public"."favorites" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "favorites_delete_own" on "public"."favorites" as permissive for delete to "authenticated" using ((customer_id = ( SELECT auth.uid() AS uid)));
create policy "favorites_insert_own" on "public"."favorites" as permissive for insert to "authenticated" with check ((customer_id = ( SELECT auth.uid() AS uid)));
create policy "favorites_read_own" on "public"."favorites" as permissive for select to "authenticated" using ((customer_id = ( SELECT auth.uid() AS uid)));
create policy "flower_types_admin_all" on "public"."flower_types" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "flower_types_read_active" on "public"."flower_types" as permissive for select to "anon", "authenticated" using ((is_active = true));
create policy "inventory_admin_all" on "public"."inventory" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "inventory_read_active" on "public"."inventory" as permissive for select to "anon", "authenticated" using (((EXISTS ( SELECT 1
   FROM branches b
  WHERE ((b.id = inventory.branch_id) AND b.is_active))) AND (EXISTS ( SELECT 1
   FROM (product_variants v
     JOIN products p ON ((p.id = v.product_id)))
  WHERE ((v.id = inventory.variant_id) AND v.is_active AND p.is_active)))));
create policy "notifications_owner_select" on "public"."notifications" as permissive for select to "authenticated" using ((customer_id = auth.uid()));
create policy "notifications_owner_update" on "public"."notifications" as permissive for update to "authenticated" using ((customer_id = auth.uid())) with check ((customer_id = auth.uid()));
create policy "order_inventory_reservations_admin_all" on "public"."order_inventory_reservations" as permissive for all to "authenticated" using (private.is_admin()) with check (private.is_admin());
create policy "order_addons_admin_all" on "public"."order_item_addons" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "order_addons_read_own" on "public"."order_item_addons" as permissive for select to "authenticated" using ((EXISTS ( SELECT 1
   FROM (order_items i
     JOIN orders o ON ((o.id = i.order_id)))
  WHERE ((i.id = order_item_addons.order_item_id) AND (o.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "order_flowers_admin_all" on "public"."order_item_flowers" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "order_flowers_read_own" on "public"."order_item_flowers" as permissive for select to "authenticated" using ((EXISTS ( SELECT 1
   FROM (order_items i
     JOIN orders o ON ((o.id = i.order_id)))
  WHERE ((i.id = order_item_flowers.order_item_id) AND (o.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "order_options_admin_all" on "public"."order_item_options" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "order_options_read_own" on "public"."order_item_options" as permissive for select to "authenticated" using ((EXISTS ( SELECT 1
   FROM (order_items i
     JOIN orders o ON ((o.id = i.order_id)))
  WHERE ((i.id = order_item_options.order_item_id) AND (o.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "order_items_admin_all" on "public"."order_items" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "order_items_read_own" on "public"."order_items" as permissive for select to "authenticated" using ((EXISTS ( SELECT 1
   FROM orders o
  WHERE ((o.id = order_items.order_id) AND (o.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "order_history_admin_all" on "public"."order_status_history" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "order_history_read_own" on "public"."order_status_history" as permissive for select to "authenticated" using ((EXISTS ( SELECT 1
   FROM orders o
  WHERE ((o.id = order_status_history.order_id) AND (o.customer_id = ( SELECT auth.uid() AS uid))))));
create policy "orders_admin_all" on "public"."orders" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "orders_read_own" on "public"."orders" as permissive for select to "authenticated" using ((customer_id = ( SELECT auth.uid() AS uid)));
create policy "product_addons_admin_all" on "public"."product_addons" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "product_addons_read_active" on "public"."product_addons" as permissive for select to "anon", "authenticated" using (((is_active = true) AND (EXISTS ( SELECT 1
   FROM ((products p
     JOIN product_variants v ON ((v.id = product_addons.addon_variant_id)))
     JOIN products ap ON ((ap.id = v.product_id)))
  WHERE ((p.id = v.product_id) AND (p.is_active = true) AND (ap.is_active = true) AND (v.is_active = true))))));
create policy "product_components_admin_all" on "public"."product_components" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "product_components_read_active" on "public"."product_components" as permissive for select to "anon", "authenticated" using ((EXISTS ( SELECT 1
   FROM (products p
     JOIN flower_types f ON ((f.id = product_components.flower_type_id)))
  WHERE ((p.id = product_components.product_id) AND (p.is_active = true) AND (f.is_active = true)))));
create policy "product_flower_options_admin_all" on "public"."product_flower_options" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "product_flower_options_read_active" on "public"."product_flower_options" as permissive for select to "anon", "authenticated" using (((is_active = true) AND (EXISTS ( SELECT 1
   FROM (products p
     JOIN flower_types f ON ((f.id = product_flower_options.flower_type_id)))
  WHERE ((p.id = product_flower_options.product_id) AND (p.is_active = true) AND (f.is_active = true))))));
create policy "images_admin_all" on "public"."product_images" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "images_read_active" on "public"."product_images" as permissive for select to "anon", "authenticated" using ((EXISTS ( SELECT 1
   FROM products p
  WHERE ((p.id = product_images.product_id) AND (p.is_active = true)))));
create policy "option_groups_admin_all" on "public"."product_option_groups" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "option_groups_read_active" on "public"."product_option_groups" as permissive for select to "anon", "authenticated" using (((is_active = true) AND (EXISTS ( SELECT 1
   FROM products p
  WHERE ((p.id = product_option_groups.product_id) AND (p.is_active = true))))));
create policy "options_admin_all" on "public"."product_options" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "options_read_active" on "public"."product_options" as permissive for select to "anon", "authenticated" using (((is_active = true) AND (EXISTS ( SELECT 1
   FROM (product_option_groups g
     JOIN products p ON ((p.id = g.product_id)))
  WHERE ((g.id = product_options.group_id) AND (g.is_active = true) AND (p.is_active = true))))));
create policy "variants_admin_all" on "public"."product_variants" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "variants_read_active" on "public"."product_variants" as permissive for select to "anon", "authenticated" using (((is_active = true) AND (EXISTS ( SELECT 1
   FROM products p
  WHERE ((p.id = product_variants.product_id) AND (p.is_active = true))))));
create policy "products_admin_all" on "public"."products" as permissive for all to "authenticated" using (( SELECT private.is_admin() AS is_admin)) with check (( SELECT private.is_admin() AS is_admin));
create policy "products_read_active" on "public"."products" as permissive for select to "anon", "authenticated" using ((is_active = true));
create policy "profiles_select_own_or_admin" on "public"."profiles" as permissive for select to "authenticated" using (((id = ( SELECT auth.uid() AS uid)) OR ( SELECT private.is_admin() AS is_admin)));
create policy "profiles_update_own_or_admin" on "public"."profiles" as permissive for update to "authenticated" using (((id = ( SELECT auth.uid() AS uid)) OR ( SELECT private.is_admin() AS is_admin))) with check (((id = ( SELECT auth.uid() AS uid)) OR ( SELECT private.is_admin() AS is_admin)));
