-- Editable customer notification copy, keyed by order status.
-- The order trigger reads these rows; no client code change is required.

create table if not exists public.notification_templates (
  status text primary key,
  title_ar text not null default '',
  title_en text not null default '',
  body_ar text not null default '',
  body_en text not null default '',
  is_active boolean not null default true,
  updated_at timestamptz not null default now()
);

alter table public.notification_templates enable row level security;
revoke all on public.notification_templates from anon;
grant select, insert, update, delete on public.notification_templates to authenticated;
grant all on public.notification_templates to service_role;

drop policy if exists notification_templates_admin on public.notification_templates;
create policy notification_templates_admin
  on public.notification_templates for all
  to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));

insert into public.notification_templates
  (status, title_ar, title_en, body_ar, body_en)
values
  ('order_received',
   'تم استلام طلبك',
   'Order received',
   'استلمنا طلبك رقم {order_number} وسنبدأ تجهيزه قريباً.',
   'We received order {order_number} and will start preparing it soon.'),
  ('pending',
   'تم استلام طلبك',
   'Order received',
   'استلمنا طلبك رقم {order_number} وسنبدأ تجهيزه قريباً.',
   'We received order {order_number} and will start preparing it soon.'),
  ('confirmed',
   'تم تأكيد طلبك',
   'Order confirmed',
   'تمت مراجعة طلبك وتأكيده، وسيبدأ منسّقو الزهور في تجهيزه.',
   'Your order was reviewed and confirmed; our florists will start preparing it.'),
  ('preparing',
   'جاري تجهيز باقتك',
   'Preparing your bouquet',
   'يقوم خبير الأزهار الآن بقص السيقان وتنسيق باقتك بعناية.',
   'Our florist is now cutting stems and arranging your bouquet.'),
  ('ready',
   'باقتك جاهزة',
   'Your bouquet is ready',
   'باقتك جاهزة ومحفوظة في غرفة التبريد بانتظار المندوب.',
   'Your bouquet is ready and kept in our chilled room for the courier.'),
  ('out_for_delivery',
   'طلبك في الطريق',
   'Out for delivery',
   'خرج طلبك مع المندوب في سيارة مبردة.',
   'Your order is on the way in a chilled vehicle.'),
  ('delivered',
   'تم توصيل طلبك',
   'Order delivered',
   'تم توصيل باقتك بنجاح. نتمنى لك ولمة سعيدة!',
   'Your bouquet was delivered successfully. Enjoy the moment!'),
  ('cancelled',
   'تم إلغاء طلبك',
   'Order cancelled',
   'تم إلغاء طلبك. تواصل معنا لأي استفسار.',
   'Your order was cancelled. Contact us for any help.')
on conflict (status) do nothing;

create or replace function public.notify_order_events()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key text;
  v_template public.notification_templates%rowtype;
begin
  if tg_op = 'INSERT' then
    v_key := 'order_received';
  elsif new.status is distinct from old.status then
    v_key := new.status::text;
  else
    return new;
  end if;

  select * into v_template
  from public.notification_templates
  where status = v_key and is_active = true;

  if not found then
    return new;
  end if;

  insert into public.notifications (
    customer_id, title_ar, title_en, body_ar, body_en, order_id
  ) values (
    new.customer_id,
    replace(v_template.title_ar, '{order_number}', coalesce(new.order_number, '')),
    replace(v_template.title_en, '{order_number}', coalesce(new.order_number, '')),
    replace(v_template.body_ar, '{order_number}', coalesce(new.order_number, '')),
    replace(v_template.body_en, '{order_number}', coalesce(new.order_number, '')),
    new.id
  );

  return new;
end;
$$;
