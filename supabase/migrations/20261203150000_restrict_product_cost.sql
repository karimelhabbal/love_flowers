-- Keep internal product cost out of every customer query.
--
-- Before this migration `anon` and `authenticated` held a table-wide SELECT on
-- public.products, so `select=*` returned `cost_egp` — the internal margin —
-- to anyone holding the public key, including signed-out visitors.
--
-- Column privileges are the only way to hide a column while RLS still allows
-- the row. The storefront now selects an explicit column list
-- (lib/features/catalog/data/datasources/product_columns.dart), and admin
-- screens read the cost through public.admin_product_costs.
--
-- Writes are unaffected: the admin product form keeps table-wide
-- INSERT/UPDATE, and RLS still blocks those for customers.

begin;

revoke select on public.products from anon, authenticated;

grant select (
  id,
  category_id,
  name_ar,
  name_en,
  description_ar,
  description_en,
  product_type,
  is_featured,
  is_active,
  sort_order,
  allow_customization,
  created_at,
  updated_at,
  slug,
  barcode,
  freshness_days
) on public.products to anon, authenticated;

-- Admin-only projection of the restricted column. The view runs as its owner
-- so it can read `cost_egp`; the WHERE clause keeps it empty for customers.
create or replace view public.admin_product_costs
with (security_invoker = false, security_barrier = true)
as
select p.id as product_id, p.cost_egp
from public.products p
where (select private.is_admin());

revoke all on public.admin_product_costs from anon, authenticated;
grant select on public.admin_product_costs to authenticated;

comment on view public.admin_product_costs is
  'Admin-only read access to products.cost_egp, which is not granted to customers.';

notify pgrst, 'reload schema';

commit;
