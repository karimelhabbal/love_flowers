-- Customer order notifications + realtime delivery.

create index if not exists notifications_customer_created_idx
  on public.notifications (customer_id, created_at desc);

drop policy if exists notifications_owner_select on public.notifications;
create policy notifications_owner_select
  on public.notifications
  for select
  to authenticated
  using (customer_id = (select auth.uid()));

drop policy if exists notifications_owner_update on public.notifications;
create policy notifications_owner_update
  on public.notifications
  for update
  to authenticated
  using (customer_id = (select auth.uid()))
  with check (customer_id = (select auth.uid()));

create or replace function public.notify_order_events()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_title_ar text;
  v_title_en text;
  v_body_ar text;
  v_body_en text;
begin
  if tg_op = 'INSERT' then
    v_title_ar := 'تم استلام طلبك';
    v_title_en := 'Order received';
    v_body_ar := 'استلمنا طلبك رقم ' || coalesce(new.order_number, '') ||
      ' وسنبدأ تجهيزه قريباً.';
    v_body_en := 'We received order ' || coalesce(new.order_number, '') ||
      ' and will start preparing it soon.';
  elsif new.status is distinct from old.status then
    case new.status
      when 'confirmed' then
        v_title_ar := 'تم تأكيد طلبك';
        v_title_en := 'Order confirmed';
        v_body_ar := 'تمت مراجعة طلبك وتأكيده، وسيبدأ منسّقو الزهور في تجهيزه.';
        v_body_en := 'Your order was reviewed and confirmed; our florists will start preparing it.';
      when 'preparing' then
        v_title_ar := 'جاري تجهيز باقتك';
        v_title_en := 'Preparing your bouquet';
        v_body_ar := 'يقوم خبير الأزهار الآن بقص السيقان وتنسيق باقتك بعناية.';
        v_body_en := 'Our florist is now cutting stems and arranging your bouquet.';
      when 'ready' then
        v_title_ar := 'باقتك جاهزة';
        v_title_en := 'Your bouquet is ready';
        v_body_ar := 'باقتك جاهزة ومحفوظة في غرفة التبريد بانتظار المندوب.';
        v_body_en := 'Your bouquet is ready and kept in our chilled room for the courier.';
      when 'out_for_delivery' then
        v_title_ar := 'طلبك في الطريق';
        v_title_en := 'Out for delivery';
        v_body_ar := 'خرج طلبك مع المندوب في سيارة مبردة.';
        v_body_en := 'Your order is on the way in a chilled vehicle.';
      when 'delivered' then
        v_title_ar := 'تم توصيل طلبك';
        v_title_en := 'Order delivered';
        v_body_ar := 'تم توصيل باقتك بنجاح. نتمنى لك ولمة سعيدة!';
        v_body_en := 'Your bouquet was delivered successfully. Enjoy the moment!';
      when 'cancelled' then
        v_title_ar := 'تم إلغاء طلبك';
        v_title_en := 'Order cancelled';
        v_body_ar := 'تم إلغاء طلبك. تواصل معنا لأي استفسار.';
        v_body_en := 'Your order was cancelled. Contact us for any help.';
      else
        return new;
    end case;
  else
    return new;
  end if;

  insert into public.notifications (
    customer_id, title_ar, title_en, body_ar, body_en, order_id
  ) values (
    new.customer_id, v_title_ar, v_title_en, v_body_ar, v_body_en, new.id
  );

  return new;
end;
$$;

drop trigger if exists trg_notify_order_events on public.orders;
create trigger trg_notify_order_events
  after insert or update of status on public.orders
  for each row execute function public.notify_order_events();

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'notifications'
  ) then
    alter publication supabase_realtime add table public.notifications;
  end if;
end $$;
