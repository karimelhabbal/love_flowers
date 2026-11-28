-- =============================================================================
-- Love Flowers — FINAL STAGING / DEMO SEED  (TEST DATA ONLY — NOT PRODUCTION)
-- =============================================================================
-- ⚠️ كل الصفوف هنا تجريبية بادئة [TEST] / STG. الأسعار ورسوم التوصيل عينات،
--    ليست قائمة الأسعار المعتمدة للمتجر. لا تنفّذ هذا الملف على متجر حقيقي.
--
-- فحص التوافق:
--   * لا توجد ملفات Migrations 001–013 داخل هذا المشروع، والسجل المسجّل على
--     Supabase يحتوي migration واحد فقط: 20261124223558_create_notifications_with_rls.
--   * تم التحقق من التوافق مباشرة مع الـ Schema الحقيقي لكل جداول public
--     (30 جدولًا) عبر استعراض الأعمدة/القيود، وليس عبر ملفات Migrations.
--   * لا تغيير Schema، لا RPC جديدة، لا Service Role Key في التطبيق.
--
-- طريقة الآمنة:
--   1) ارفع يدويًا محتويات staging_assets/ إلى bucket product-images داخل المجلدات
--      products/ و categories/ و flowers/ (بدون بادئة staging).
--   2) شغّل الملف في SQL Editor بحساب يملك صلاحية كتابة public.
--   3) راجع نتيجة SELECT في النهاية، ثم اكتب COMMIT; يدويًا إن وافقت.
--      أو اكتب ROLLBACK; يدويًا إذا ظهرت أرقام غير متوقعة.
-- =============================================================================

BEGIN;

-- 0) فرع تجريبي وحيد افتراضي.
-- checkout_cart يطلب أن الفرع = فرع السلة = فرع منطقة التوصيل،
-- كما أن client يستخدم maybeSingle() عند إنشاء السلة؛ وجود فرعين default
-- معًا يفشل إنشاء السلة. لذلك نلغي default عن باقي الفروع قبل الإدراج.
UPDATE public.branches
SET is_default = FALSE
WHERE is_default = TRUE AND slug <> 'staging-main';

INSERT INTO public.branches
  (name_ar, name_en, slug, city, is_default, is_active)
VALUES ('[TEST] فرع تجريبي', '[TEST] Staging Branch', 'staging-main', 'Cairo', TRUE, TRUE)
ON CONFLICT (slug) DO UPDATE
SET is_default = TRUE, is_active = TRUE, name_ar = EXCLUDED.name_ar;

-- 1) الأقسام (image_path داخل نفس bucket)
INSERT INTO public.categories
  (name_ar, name_en, slug, image_path, sort_order, is_active)
VALUES ('[TEST] الورود', '[TEST] Roses', 'staging-roses',
        'categories/roses.png', 1, TRUE),
       ('[TEST] الهدايا', '[TEST] Gifts', 'staging-gifts',
        'categories/gifts.png', 2, TRUE),
       ('[TEST] المناسبات', '[TEST] Occasions', 'staging-occasions',
        'categories/occasions.png', 3, TRUE)
ON CONFLICT (slug) DO UPDATE
SET image_path = EXCLUDED.image_path, is_active = TRUE;

-- 2) أنواع الزهور (base_price_egp بالجنيه)
INSERT INTO public.flower_types
  (name_ar, name_en, slug, base_price_egp, image_path, is_active, sort_order)
VALUES ('[TEST] ورد أحمر', '[TEST] Red Rose', 'staging-flower-red', 15.00,
        'flowers/red-rose.png', TRUE, 1),
       ('[TEST] ورد أبيض', '[TEST] White Rose', 'staging-flower-white', 18.00,
        'flowers/white-rose.png', TRUE, 2),
       ('[TEST] زنبق', '[TEST] Lily', 'staging-flower-lily', 22.00,
        'flowers/lily.png', TRUE, 3)
ON CONFLICT (slug) DO UPDATE
SET base_price_egp = EXCLUDED.base_price_egp,
    image_path = EXCLUDED.image_path, is_active = TRUE;

-- 3) المنتجات — الأسعار الحقيقية على product_variants في الخطوة 4
INSERT INTO public.products
  (category_id, name_ar, name_en, slug, description_ar, description_en,
   product_type, is_active, is_featured, allow_customization, sort_order)
SELECT c.id, '[TEST] باقة الورود الحمراء', '[TEST] Red Rose Bouquet',
       'staging-red-roses',
       'بيانات اختبار فقط - ليست منتجاً معتمداً',
       'Staging sample only - not an approved product',
       'bouquet', TRUE, TRUE, TRUE, 1
FROM public.categories c WHERE c.slug = 'staging-roses'
ON CONFLICT (slug) DO UPDATE SET is_active = TRUE, is_featured = TRUE;

INSERT INTO public.products
  (category_id, name_ar, name_en, slug, description_ar, description_en,
   product_type, is_active, is_featured, allow_customization, sort_order)
SELECT c.id, '[TEST] باقة الورود البيضاء', '[TEST] White Rose Bouquet',
       'staging-white-roses',
       'بيانات اختبار فقط - ليست منتجاً معتمداً',
       'Staging sample only - not an approved product',
       'bouquet', TRUE, TRUE, TRUE, 2
FROM public.categories c WHERE c.slug = 'staging-roses'
ON CONFLICT (slug) DO UPDATE SET is_active = TRUE, is_featured = TRUE;

INSERT INTO public.products
  (category_id, name_ar, name_en, slug, description_ar, description_en,
   product_type, is_active, is_featured, allow_customization, sort_order)
SELECT c.id, '[TEST] باقة عباد الشمس', '[TEST] Sunflower Bouquet',
       'staging-sunflowers',
       'بيانات اختبار فقط', 'Staging sample only',
       'bouquet', TRUE, FALSE, FALSE, 3
FROM public.categories c WHERE c.slug = 'staging-occasions'
ON CONFLICT (slug) DO UPDATE SET is_active = TRUE;

INSERT INTO public.products
  (category_id, name_ar, name_en, slug, description_ar, description_en,
   product_type, is_active, is_featured, allow_customization, sort_order)
SELECT c.id, '[TEST] باقة الزنبق', '[TEST] Lily Bouquet',
       'staging-lily-bouquet',
       'بيانات اختبار فقط', 'Staging sample only',
       'bouquet', TRUE, FALSE, FALSE, 4
FROM public.categories c WHERE c.slug = 'staging-roses'
ON CONFLICT (slug) DO UPDATE SET is_active = TRUE;

INSERT INTO public.products
  (category_id, name_ar, name_en, slug, description_ar, description_en,
   product_type, is_active, is_featured, allow_customization, sort_order)
SELECT c.id, '[TEST] صندوق هدايا', '[TEST] Gift Box',
       'staging-gift-box',
       'بيانات اختبار فقط', 'Staging sample only',
       'gift', TRUE, FALSE, FALSE, 5
FROM public.categories c WHERE c.slug = 'staging-gifts'
ON CONFLICT (slug) DO UPDATE SET is_active = TRUE;

INSERT INTO public.products
  (category_id, name_ar, name_en, slug, description_ar, description_en,
   product_type, is_active, is_featured, allow_customization, sort_order)
SELECT c.id, '[TEST] أوركيد', '[TEST] Orchid',
       'staging-orchid',
       'بيانات اختبار فقط', 'Staging sample only',
       'flower', TRUE, FALSE, FALSE, 6
FROM public.categories c WHERE c.slug = 'staging-gifts'
ON CONFLICT (slug) DO UPDATE SET is_active = TRUE;

INSERT INTO public.products
  (name_ar, name_en, slug, description_ar, description_en,
   product_type, is_active, sort_order)
VALUES ('[TEST] شريط حرير', '[TEST] Ribbon', 'staging-ribbon',
        'إضافة اختبار', 'Staging add-on only', 'accessory', TRUE, 7)
ON CONFLICT (slug) DO UPDATE SET is_active = TRUE;

-- 4) Variants — أسعار عينات بالجنيه المصري
INSERT INTO public.product_variants
  (product_id, sku, name_ar, name_en, price_egp, compare_at_price_egp, is_default, is_active)
SELECT p.id, 'STG-ROSE-01', '[TEST] متوسط', '[TEST] Medium', 250.00, 300.00, TRUE, TRUE
FROM public.products p WHERE p.slug = 'staging-red-roses'
ON CONFLICT (sku) DO UPDATE SET price_egp = EXCLUDED.price_egp,
  compare_at_price_egp = EXCLUDED.compare_at_price_egp, is_active = TRUE;

INSERT INTO public.product_variants
  (product_id, sku, name_ar, name_en, price_egp, compare_at_price_egp, is_default, is_active)
SELECT p.id, 'STG-WHITE-01', '[TEST] متوسط', '[TEST] Medium', 280.00, 320.00, TRUE, TRUE
FROM public.products p WHERE p.slug = 'staging-white-roses'
ON CONFLICT (sku) DO UPDATE SET price_egp = EXCLUDED.price_egp,
  compare_at_price_egp = EXCLUDED.compare_at_price_egp, is_active = TRUE;

INSERT INTO public.product_variants
  (product_id, sku, name_ar, name_en, price_egp, is_default, is_active)
SELECT p.id, 'STG-SUN-01', '[TEST] قياسي', '[TEST] Standard', 220.00, TRUE, TRUE
FROM public.products p WHERE p.slug = 'staging-sunflowers'
ON CONFLICT (sku) DO UPDATE SET price_egp = EXCLUDED.price_egp, is_active = TRUE;

INSERT INTO public.product_variants
  (product_id, sku, name_ar, name_en, price_egp, is_default, is_active)
SELECT p.id, 'STG-LILY-01', '[TEST] قياسي', '[TEST] Standard', 320.00, TRUE, TRUE
FROM public.products p WHERE p.slug = 'staging-lily-bouquet'
ON CONFLICT (sku) DO UPDATE SET price_egp = EXCLUDED.price_egp, is_active = TRUE;

INSERT INTO public.product_variants
  (product_id, sku, name_ar, name_en, price_egp, is_default, is_active)
SELECT p.id, 'STG-GIFT-01', '[TEST] قياسي', '[TEST] Standard', 180.00, TRUE, TRUE
FROM public.products p WHERE p.slug = 'staging-gift-box'
ON CONFLICT (sku) DO UPDATE SET price_egp = EXCLUDED.price_egp, is_active = TRUE;

INSERT INTO public.product_variants
  (product_id, sku, name_ar, name_en, price_egp, is_default, is_active)
SELECT p.id, 'STG-ORCHID-01', '[TEST] قياسي', '[TEST] Standard', 150.00, TRUE, TRUE
FROM public.products p WHERE p.slug = 'staging-orchid'
ON CONFLICT (sku) DO UPDATE SET price_egp = EXCLUDED.price_egp, is_active = TRUE;

INSERT INTO public.product_variants
  (product_id, sku, name_ar, name_en, price_egp, is_default, is_active)
SELECT p.id, 'STG-RIBBON-01', '[TEST] أحمر', '[TEST] Red', 10.00, TRUE, TRUE
FROM public.products p WHERE p.slug = 'staging-ribbon'
ON CONFLICT (sku) DO UPDATE SET price_egp = EXCLUDED.price_egp, is_active = TRUE;

-- 5) صور المنتجات — المسارات يجب أن تطابق الملفات المرفوعة إلى product-images
INSERT INTO public.product_images
  (product_id, storage_path, alt_text_ar, alt_text_en, sort_order, is_primary)
SELECT p.id, x.path, '[TEST] صورة تجريبية', '[TEST] staging image', 0, TRUE
FROM public.products p
JOIN (VALUES
  ('staging-red-roses', 'products/red-roses.png'),
  ('staging-white-roses', 'products/white-roses.png'),
  ('staging-sunflowers', 'products/sunflowers.png'),
  ('staging-lily-bouquet', 'products/lily-bouquet.png'),
  ('staging-gift-box', 'products/gift-box.png'),
  ('staging-orchid', 'products/orchid.png'),
  ('staging-ribbon', 'products/ribbon.png')
) AS x(slug, path) ON x.slug = p.slug
WHERE NOT EXISTS (
  SELECT 1 FROM public.product_images i
  WHERE i.product_id = p.id AND i.storage_path = x.path
);

-- صورة ثانية لباقة الورود الحمراء لاختبار المعرض
INSERT INTO public.product_images
  (product_id, storage_path, alt_text_ar, alt_text_en, sort_order, is_primary)
SELECT p.id, 'products/red-roses-2.png', '[TEST] صورة ثانية',
       '[TEST] second staging image', 1, FALSE
FROM public.products p
WHERE p.slug = 'staging-red-roses'
  AND NOT EXISTS (
    SELECT 1 FROM public.product_images i
    WHERE i.product_id = p.id AND i.storage_path = 'products/red-roses-2.png'
  );

-- 6) مخزون الفرع لكل Variant (checkout_cart يحجز منه)
INSERT INTO public.inventory (branch_id, variant_id, quantity, reserved_quantity)
SELECT b.id, v.id,
       CASE v.sku
         WHEN 'STG-ROSE-01' THEN 60
         WHEN 'STG-WHITE-01' THEN 40
         WHEN 'STG-RIBBON-01' THEN 100
         ELSE 25
       END,
       0
FROM public.branches b
CROSS JOIN public.product_variants v
WHERE b.slug = 'staging-main'
  AND v.sku LIKE 'STG-%'
  AND NOT EXISTS (
    SELECT 1 FROM public.inventory i
    WHERE i.branch_id = b.id AND i.variant_id = v.id
  );

-- 7) مخزون الزهور في الفرع
INSERT INTO public.branch_flower_inventory (branch_id, flower_type_id, quantity, reserved_quantity)
SELECT b.id, f.id, 200, 0
FROM public.branches b
CROSS JOIN public.flower_types f
WHERE b.slug = 'staging-main'
  AND f.slug LIKE 'staging-flower-%'
  AND NOT EXISTS (
    SELECT 1 FROM public.branch_flower_inventory x
    WHERE x.branch_id = b.id AND x.flower_type_id = f.id
  );

-- 8) خيارات التخصيص للباقات القابلة للتخصيص
INSERT INTO public.product_flower_options
  (product_id, flower_type_id, price_override_egp, min_quantity, max_quantity, sort_order, is_active)
SELECT p.id, f.id, NULL,
       CASE WHEN f.slug = 'staging-flower-red' THEN 3 ELSE 0 END,
       20, f.sort_order, TRUE
FROM public.products p
CROSS JOIN public.flower_types f
WHERE p.slug IN ('staging-red-roses', 'staging-white-roses')
  AND f.slug LIKE 'staging-flower-%'
  AND NOT EXISTS (
    SELECT 1 FROM public.product_flower_options x
    WHERE x.product_id = p.id AND x.flower_type_id = f.id
  );

INSERT INTO public.product_components (product_id, flower_type_id, quantity_per_unit)
SELECT p.id, f.id, 6
FROM public.products p
CROSS JOIN public.flower_types f
WHERE p.slug IN ('staging-red-roses', 'staging-white-roses')
  AND f.slug = 'staging-flower-red'
  AND NOT EXISTS (
    SELECT 1 FROM public.product_components c
    WHERE c.product_id = p.id AND c.flower_type_id = f.id
  );

INSERT INTO public.product_addons
  (product_id, addon_variant_id, price_override_egp, max_quantity, sort_order, is_active)
SELECT p.id, v.id, NULL, 3, 1, TRUE
FROM public.products p
CROSS JOIN public.product_variants v
WHERE p.slug IN ('staging-red-roses', 'staging-white-roses')
  AND v.sku = 'STG-RIBBON-01'
  AND NOT EXISTS (
    SELECT 1 FROM public.product_addons a
    WHERE a.product_id = p.id AND a.addon_variant_id = v.id
  );

INSERT INTO public.product_option_groups
  (product_id, name_ar, name_en, selection_type, is_required, min_selections, max_selections, sort_order, is_active)
SELECT p.id, '[TEST] طريقة التغليف', '[TEST] Wrapping',
       'single', FALSE, 0, 1, 1, TRUE
FROM public.products p
WHERE p.slug IN ('staging-red-roses', 'staging-white-roses')
  AND NOT EXISTS (
    SELECT 1 FROM public.product_option_groups g
    WHERE g.product_id = p.id AND g.name_en = '[TEST] Wrapping'
  );

INSERT INTO public.product_options (group_id, name_ar, name_en, price_delta_egp, sort_order, is_active)
SELECT g.id, '[TEST] تغليف فاخر', '[TEST] Premium wrap', 25.00, 1, TRUE
FROM public.product_option_groups g
WHERE g.name_en = '[TEST] Wrapping'
  AND NOT EXISTS (
    SELECT 1 FROM public.product_options o
    WHERE o.group_id = g.id AND o.name_en = '[TEST] Premium wrap'
  );

INSERT INTO public.product_options (group_id, name_ar, name_en, price_delta_egp, sort_order, is_active)
SELECT g.id, '[TEST] بطاقة هدية', '[TEST] Gift card', 15.00, 2, TRUE
FROM public.product_option_groups g
WHERE g.name_en = '[TEST] Wrapping'
  AND NOT EXISTS (
    SELECT 1 FROM public.product_options o
    WHERE o.group_id = g.id AND o.name_en = '[TEST] Gift card'
  );

-- 9) مناطق التوصيل — رسوم وحد أدنى عينات
INSERT INTO public.delivery_zones
  (branch_id, name_ar, name_en, delivery_fee_egp, minimum_order_egp,
   estimated_delivery_minutes, is_active, sort_order)
SELECT b.id, '[TEST] القاهرة', '[TEST] Cairo', 30.00, 100.00, 120, TRUE, 1
FROM public.branches b
WHERE b.slug = 'staging-main'
  AND NOT EXISTS (
    SELECT 1 FROM public.delivery_zones z
    WHERE z.branch_id = b.id AND z.name_en = '[TEST] Cairo'
  );

INSERT INTO public.delivery_zones
  (branch_id, name_ar, name_en, delivery_fee_egp, minimum_order_egp,
   estimated_delivery_minutes, is_active, sort_order)
SELECT b.id, '[TEST] الجيزة', '[TEST] Giza', 40.00, 150.00, 150, TRUE, 2
FROM public.branches b
WHERE b.slug = 'staging-main'
  AND NOT EXISTS (
    SELECT 1 FROM public.delivery_zones z
    WHERE z.branch_id = b.id AND z.name_en = '[TEST] Giza'
  );

-- 10) تحقق للقراءة فقط — القيم المتوقعة بعد التنفيذ
SELECT
  (SELECT count(*) FROM public.branches WHERE slug = 'staging-main' AND is_default AND is_active) AS staging_default_branches,
  (SELECT count(*) FROM public.categories WHERE is_active AND slug LIKE 'staging-%') AS staging_categories,
  (SELECT count(*) FROM public.products WHERE is_active AND slug LIKE 'staging-%') AS staging_products,
  (SELECT count(*) FROM public.product_variants WHERE is_active AND sku LIKE 'STG-%') AS staging_variants,
  (SELECT count(*) FROM public.product_images WHERE storage_path LIKE 'products/%') AS staging_images,
  (SELECT count(*) FROM public.flower_types WHERE is_active AND slug LIKE 'staging-flower-%') AS staging_flowers,
  (SELECT count(*) FROM public.inventory WHERE quantity > 0) AS stock_rows,
  (SELECT count(*) FROM public.delivery_zones WHERE is_active AND name_en LIKE '[TEST]%') AS staging_zones;
-- المتوقع: 1, 3, 7, 7, 8, 3, 7, 2

-- COMMIT;   -- اكتبه يدويًا فقط بعد مراجعة الأرقام أعلاه
-- ROLLBACK;
