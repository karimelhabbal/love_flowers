-- Editable storefront copy and imagery (hero, banners, gift card).
-- Public clients read active blocks; only admins may write.

create table if not exists public.content_blocks (
  key text primary key,
  image_path text,
  title_ar text not null default '',
  title_en text not null default '',
  body_ar text not null default '',
  body_en text not null default '',
  cta_label_ar text not null default '',
  cta_label_en text not null default '',
  cta_route text not null default '',
  is_active boolean not null default true,
  sort_order integer not null default 0,
  updated_at timestamptz not null default now()
);

alter table public.content_blocks enable row level security;
revoke all on public.content_blocks from anon;
grant select on public.content_blocks to anon, authenticated;
grant all on public.content_blocks to service_role;

drop policy if exists content_blocks_public_read on public.content_blocks;
create policy content_blocks_public_read
  on public.content_blocks for select
  to anon, authenticated
  using (is_active = true);

drop policy if exists content_blocks_admin_all on public.content_blocks;
create policy content_blocks_admin_all
  on public.content_blocks for all
  to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));

insert into public.content_blocks
  (key, title_ar, title_en, body_ar, body_en, cta_label_ar, cta_label_en, cta_route, sort_order)
values
  ('home_hero',
   'مجموعة الربيع – عبير البساتين',
   'Spring Collection – Garden Bloom',
   'تنسيقات فنية مستوحاة من الطبيعة الغنّاء بأيدي منسّقينا المحترفين لإسعاد من تحب.',
   'Artful arrangements inspired by nature, handcrafted by our florists.',
   'تسوّق المجموعة',
   'Shop the collection',
   '/shop', 0),
  ('home_bespoke',
   'ورشة التنسيق الخاصة',
   'Private styling workshop',
   'اختر نوع الورد وعدد الأغصان والتغليف، ودع منسّقينا يصنعون باقتك.',
   'Choose the flowers, stems and wrap; our florists craft the rest.',
   'ابدأ التخصيص',
   'Start customizing',
   '/bespoke-builder', 10),
  ('categories_seasonal',
   'تشكيلات الموسم الخاصة',
   'The seasonal edit',
   'توليفات زهرية حصرية تجسد ألوان الربيع بلمسة شاعرية.',
   'Exclusive floral compositions capturing the colours of spring.',
   'استكشف التشكيلة',
   'Explore the edit',
   '/shop', 20),
  ('gift_card',
   'بطاقة إهداء مجانية',
   'Complimentary gift card',
   'أضف رسالتك بخط اليد على بطاقة أنيقة مع كل باقة.',
   'Add a handwritten note on a keepsake card with every bouquet.',
   '',
   '',
   '/shop', 30)
on conflict (key) do nothing;
