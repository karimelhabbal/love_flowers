/// Columns of `public.products` that every client may read.
///
/// `cost_egp` is deliberately absent: it is internal margin data. Database
/// privileges grant `select` on these columns only, so a `select('*')` would
/// be rejected by PostgREST for customers. Admin screens read the cost through
/// `public.admin_product_costs`, which is gated by `private.is_admin()`.
const String productPublicColumns =
    'id, category_id, name_ar, name_en, description_ar, description_en, '
    'product_type, is_featured, is_active, sort_order, allow_customization, '
    'created_at, updated_at, slug, barcode, freshness_days';
