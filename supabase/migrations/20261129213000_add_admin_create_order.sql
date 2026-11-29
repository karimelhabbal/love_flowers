create or replace function public.admin_create_order(p_customer_id uuid,p_address jsonb,p_items jsonb,p_checkout_key uuid,p_delivery_date date,p_delivery_time_slot text,p_customer_notes text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare a record;e record;v record;i record;s record;b uuid;o uuid;n text;st numeric:=0;df numeric:=0;tt numeric:=0;oi uuid;
begin
if not private.is_admin() then raise exception 'Admin only'; end if;
if p_customer_id is null or p_address is null or p_checkout_key is null or p_items is null or jsonb_typeof(p_items)<>'array' or jsonb_array_length(p_items)=0 then raise exception 'Missing order info'; end if;
if p_delivery_date is null or nullif(trim(p_delivery_time_slot),'') is null then raise exception 'Delivery date and slot required'; end if;
if nullif(p_address->>'zone_id','') is null or nullif(p_address->>'recipient_name','') is null or nullif(p_address->>'recipient_phone','') is null or nullif(p_address->>'city','') is null or nullif(p_address->>'district','') is null or nullif(p_address->>'street','') is null then raise exception 'Complete delivery address is required'; end if;
select id,order_number,total_egp into e from public.orders where customer_id=p_customer_id and checkout_key=p_checkout_key;
if found then return jsonb_build_object('success',true,'existing',true,'order_id',e.id,'order_number',e.order_number,'total_egp',e.total_egp); end if;
select z.* into a from public.delivery_zones z where z.id=(p_address->>'zone_id')::uuid and z.is_active;
if not found then raise exception 'Delivery zone unavailable'; end if;
if not exists(select 1 from public.branches where id=a.branch_id and is_active) then raise exception 'Branch inactive'; end if;
b:=a.branch_id; df:=a.delivery_fee_egp;
for i in select * from jsonb_to_recordset(p_items) as x(product_id uuid,quantity int) loop
 if i.quantity is null or i.quantity<1 or i.quantity>99 then raise exception 'Invalid quantity'; end if;
 select p.name_ar,p.name_en,pv.id vid,pv.name_ar vna,pv.name_en vne,pv.sku,pv.price_egp into v from public.products p join public.product_variants pv on pv.product_id=p.id and pv.is_default and pv.is_active where p.id=i.product_id and p.is_active limit 1;
 if not found then raise exception 'Product unavailable'; end if;
 select quantity,reserved_quantity into s from public.inventory where branch_id=b and variant_id=v.vid;
 if not found or s.quantity-s.reserved_quantity<i.quantity then raise exception 'Insufficient stock'; end if;
 st:=st+round(v.price_egp*i.quantity,2);
end loop;
if st<a.minimum_order_egp then raise exception 'Below minimum %',a.minimum_order_egp; end if;
tt:=round(st+df,2);
insert into public.orders(customer_id,branch_id,address_id,checkout_key,status,payment_method,payment_status,subtotal_egp,delivery_fee_egp,discount_egp,total_egp,recipient_name,recipient_phone,delivery_city,delivery_district,delivery_street,delivery_building,delivery_floor,delivery_apartment,delivery_landmark,delivery_notes,delivery_date,delivery_time_slot,customer_notes)
values(p_customer_id,b,null,p_checkout_key,'confirmed','cash_on_delivery','pending',st,df,0,tt,p_address->>'recipient_name',p_address->>'recipient_phone',p_address->>'city',p_address->>'district',p_address->>'street',p_address->>'building',p_address->>'floor',p_address->>'apartment',p_address->>'landmark',p_address->>'notes',p_delivery_date,trim(p_delivery_time_slot),p_customer_notes) returning id,order_number into o,n;
for i in select * from jsonb_to_recordset(p_items) as x(product_id uuid,quantity int) loop
 select p.name_ar,p.name_en,pv.id vid,pv.name_ar vna,pv.name_en vne,pv.sku,pv.price_egp into v from public.products p join public.product_variants pv on pv.product_id=p.id and pv.is_default and pv.is_active where p.id=i.product_id and p.is_active limit 1;
 update public.inventory set reserved_quantity=reserved_quantity+i.quantity,updated_at=now() where branch_id=b and variant_id=v.vid and quantity-reserved_quantity>=i.quantity returning id into oi;
 if oi is null then raise exception 'Insufficient stock'; end if;
 insert into public.order_inventory_reservations(order_id,inventory_id,quantity) values(o,oi,i.quantity);
 insert into public.order_items(order_id,product_id,variant_id,product_name_ar,product_name_en,variant_name_ar,variant_name_en,sku,unit_price_egp,quantity,line_total_egp) values(o,i.product_id,v.vid,v.name_ar,v.name_en,v.vna,v.vne,v.sku,v.price_egp,i.quantity,round(v.price_egp*i.quantity,2));
end loop;
insert into public.order_status_history(order_id,old_status,new_status,changed_by,note) values(o,null,'confirmed',auth.uid(),'Manual order created by admin');
return jsonb_build_object('success',true,'existing',false,'order_id',o,'order_number',n,'subtotal_egp',st,'delivery_fee_egp',df,'total_egp',tt,'currency','EGP','payment_method','cash_on_delivery');
end $$;
