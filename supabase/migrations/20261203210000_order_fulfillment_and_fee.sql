-- Store pickup and per-order delivery fee controlled by the admin at approval.
-- Additive only: existing orders default to delivery with their current fee.

alter table public.orders
  add column if not exists fulfillment_type text not null default 'delivery',
  add column if not exists pickup_branch_id uuid references public.branches(id) on delete set null;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.orders'::regclass
      and conname = 'orders_fulfillment_type_check'
  ) then
    alter table public.orders
      add constraint orders_fulfillment_type_check
      check (fulfillment_type in ('delivery', 'pickup')) not valid;
  end if;
end $$;

alter table public.orders validate constraint orders_fulfillment_type_check;
create index if not exists orders_fulfillment_type_idx
  on public.orders (fulfillment_type);

create or replace function public.admin_set_order_fulfillment(
  p_order_id uuid,
  p_fulfillment_type text,
  p_delivery_fee numeric,
  p_pickup_branch_id uuid default null
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order record;
  v_fee numeric(12,2);
  v_total numeric(12,2);
  v_branch_id uuid;
begin
  if not private.is_admin() then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  if p_order_id is null
     or p_fulfillment_type not in ('delivery', 'pickup') then
    raise exception 'Invalid fulfillment request';
  end if;

  if p_delivery_fee is null or p_delivery_fee < 0 then
    raise exception 'Delivery fee must be zero or greater';
  end if;

  select id, branch_id, subtotal_egp, discount_egp, status
  into v_order
  from public.orders
  where id = p_order_id
  for update;

  if not found then
    raise exception 'Order not found';
  end if;

  if v_order.status in ('delivered', 'cancelled') then
    raise exception 'Delivered or cancelled orders cannot be changed';
  end if;

  if p_fulfillment_type = 'pickup' then
    v_fee := 0;
    v_branch_id := coalesce(p_pickup_branch_id, v_order.branch_id);
    if not exists (
      select 1 from public.branches
      where id = v_branch_id and is_active = true
    ) then
      raise exception 'Pickup branch is not active';
    end if;
  else
    v_fee := round(p_delivery_fee, 2);
    v_branch_id := null;
  end if;

  v_total := round(v_order.subtotal_egp - v_order.discount_egp + v_fee, 2);

  update public.orders
  set fulfillment_type = p_fulfillment_type,
      pickup_branch_id = v_branch_id,
      delivery_fee_egp = v_fee,
      total_egp = v_total,
      updated_at = now()
  where id = p_order_id;

  return jsonb_build_object(
    'success', true,
    'order_id', p_order_id,
    'fulfillment_type', p_fulfillment_type,
    'delivery_fee_egp', v_fee,
    'total_egp', v_total,
    'currency', 'EGP'
  );
end;
$$;

revoke all on function public.admin_set_order_fulfillment(
  uuid, text, numeric, uuid
) from public, anon;
grant execute on function public.admin_set_order_fulfillment(
  uuid, text, numeric, uuid
) to authenticated;
