-- Close the remaining gaps between the storefront and the owner dashboard.
--
-- 1. content_blocks had an admin RLS policy but no write GRANT for
--    authenticated users, so every save from the dashboard failed silently.
-- 2. Copy that used to live only in AppStrings is seeded as editable blocks.
--    `on conflict do nothing` preserves anything the owner already changed.
-- 3. Two narrow SECURITY DEFINER helpers: a manual broadcast (admins only)
--    and an atomic "make this product image primary" update. Both re-check
--    admin membership themselves instead of trusting the client.
--
-- No delivery zones, fees, prices or customer data are touched.

begin;

-- The RLS policy still restricts these statements to admins.
grant insert, update, delete on public.content_blocks to authenticated;

insert into public.content_blocks
  (key, title_ar, title_en, body_ar, body_en, sort_order)
values
  ('onboarding_1_title', 'أجمل الزهور لكل لحظة', 'Beautiful flowers for every moment', '', '', 100),
  ('onboarding_1_body', '', '', 'باقات مصممة بعناية لتحمل مشاعرك إلى من تحب', 'Handcrafted bouquets that carry your feelings to those you love', 101),
  ('onboarding_2_title', 'توصيل في نفس اليوم', 'Same-day delivery', '', '', 102),
  ('onboarding_2_body', '', '', 'اطلب بسهولة واستلم طلبك في الوقت المناسب', 'Order easily and receive your flowers right on time', 103),
  ('onboarding_3_title', 'لمستك الشخصية', 'Your personal touch', '', '', 104),
  ('onboarding_3_body', '', '', 'أضف بطاقة ورسالة خاصة مع كل باقة', 'Add a card and a personal message to every bouquet', 105),
  ('about_body', '', '', 'زهور الحب — متجر زهور وهدايا نصنع كل باقة بعناية لنقل مشاعرك.', 'Love Flowers — a flowers and gifts shop. Every bouquet is arranged with care to carry your feelings.', 110),
  ('privacy_body', '', '', 'تُستخدم بيانات حسابك وعناوينك وطلباتك لتقديم خدمة التوصيل فقط. لا تتم مشاركتها مع أطراف أخرى.', 'Your account, addresses and orders are used only to fulfil delivery. They are not shared with third parties.', 111),
  ('contact_body', '', '', 'تواصل معنا على +201066190642 أو زر المحل في شارع العاشر من رمضان، المنزلة، الدقهلية.', 'Call us on +201066190642 or visit 10th of Ramadan Street, El Manzala, Dakahlia, Egypt.', 112),
  ('care_instructions_body', '', '', 'مرفق مع الباقة غذاء الزهور الطبيعي وتعليمات قص الأطراف بميل 45 درجة.', 'Includes flower food and a 45° stem-cut guide.', 120),
  ('delivery_schedule_body', '', '', 'القاهرة والجيزة — يُحدد الموعد بدقة عند إتمام الطلب.', 'Cairo & Giza — exact window confirmed at checkout.', 121),
  ('delivery_within_two_hours', '', '', 'توصيل اليوم خلال ساعتين', 'Same-day delivery within 2 hours', 122),
  ('care_guarantee_body', '', '', 'نضمن حيوية الزهور لمدة {days} أيام من الاستلام.', 'We guarantee freshness for {days} days after delivery.', 123),
  ('freshness_guarantee', '', '', 'ضمان النضارة {days} أيام', '{days}-day freshness guarantee', 124),
  ('help_support_body', '', '', 'تواصل مع منسق الزهور عبر واتساب أو اتصل بنا على +201066190642.', 'Chat with our florist on WhatsApp or call +201066190642.', 125),
  ('occasion_love_and_romance', '', '', 'الحب والرومانسية', 'Love & romance', 130),
  ('occasion_birthdays', '', '', 'أعياد الميلاد', 'Birthdays', 131),
  ('occasion_new_baby', '', '', 'تهنئة ومولود جديد', 'New baby & congratulations', 132),
  ('occasion_apology', '', '', 'اعتذار وشكر', 'Apology & thanks', 133),
  ('occasion_weddings', '', '', 'الأعراس', 'Weddings', 134),
  ('occasion_thank_you', '', '', 'شكراً لك', 'Thank you', 135)
on conflict (key) do nothing;

-- Manual customer message. The insert trigger dispatches FCM for each row.
create or replace function public.admin_broadcast_notification(
  p_title_ar text,
  p_title_en text,
  p_body_ar text,
  p_body_en text,
  p_customers_only boolean default true
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rec record;
  v_count integer := 0;
begin
  if not (select private.is_admin()) then
    raise exception 'Admin only';
  end if;
  if coalesce(btrim(p_title_ar), '') = '' or coalesce(btrim(p_title_en), '') = ''
     or coalesce(btrim(p_body_ar), '') = '' or coalesce(btrim(p_body_en), '') = '' then
    raise exception 'Arabic and English title and body are required';
  end if;
  if length(p_title_ar) > 120 or length(p_title_en) > 120
     or length(p_body_ar) > 1000 or length(p_body_en) > 1000 then
    raise exception 'Message is too long';
  end if;

  for v_rec in
    select id from public.profiles
    where p_customers_only = false or coalesce(role, 'customer') <> 'admin'
  loop
    insert into public.notifications
      (customer_id, title_ar, title_en, body_ar, body_en)
    values
      (v_rec.id, btrim(p_title_ar), btrim(p_title_en), btrim(p_body_ar), btrim(p_body_en));
    v_count := v_count + 1;
  end loop;

  return v_count;
end;
$$;

revoke all on function public.admin_broadcast_notification(text, text, text, text, boolean)
  from public, anon, authenticated;
grant execute on function public.admin_broadcast_notification(text, text, text, text, boolean)
  to authenticated;

-- Keep exactly one primary image per product even if two clients save at once.
create or replace function public.admin_set_primary_product_image(p_image_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_product_id uuid;
begin
  if not (select private.is_admin()) then
    raise exception 'Admin only';
  end if;

  select product_id into v_product_id
  from public.product_images
  where id = p_image_id;

  if v_product_id is null then
    raise exception 'Product image not found';
  end if;

  update public.product_images
     set is_primary = false
   where product_id = v_product_id and is_primary = true;

  update public.product_images
     set is_primary = true
   where id = p_image_id;

  return true;
end;
$$;

revoke all on function public.admin_set_primary_product_image(uuid)
  from public, anon, authenticated;
grant execute on function public.admin_set_primary_product_image(uuid)
  to authenticated;

notify pgrst, 'reload schema';

commit;
