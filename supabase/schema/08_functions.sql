-- Functions and RPCs
-- Generated from the linked Supabase project by supabase/schema/dump_schema.js
-- Includes SECURITY DEFINER helpers, trigger functions and PostgREST RPCs.
-- Do not edit by hand: re-run the dump instead.

CREATE OR REPLACE FUNCTION private.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  insert into public.profiles (id, full_name)
  values (
    new.id,
    nullif(trim(new.raw_user_meta_data ->> 'full_name'), '')
  );

  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION private.is_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1
    from public.profiles
    where id = (select auth.uid())
      and role = 'admin'
  );
$function$;

CREATE OR REPLACE FUNCTION private.log_order_status_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_note text;
BEGIN
  IF NEW.status IS NOT DISTINCT FROM OLD.status THEN
    RETURN NEW;
  END IF;

  v_note := nullif(
    pg_catalog.btrim(
      pg_catalog.current_setting('app.order_status_note', true)
    ),
    ''
  );

  INSERT INTO public.order_status_history (
    order_id,
    old_status,
    new_status,
    changed_by,
    note
  )
  VALUES (
    NEW.id,
    OLD.status,
    NEW.status,
    auth.uid(),
    v_note
  );

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION private.prevent_profile_role_escalation()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
  IF NEW.role IS DISTINCT FROM OLD.role THEN

    IF COALESCE(auth.role(), '') <> 'service_role'
       AND NOT private.is_admin() THEN

      RAISE EXCEPTION USING
        ERRCODE = '42501',
        MESSAGE = 'admin_required_to_change_user_role';

    END IF;

  END IF;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION private.set_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  new.updated_at = now();
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION private.sync_order_inventory_reservations()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_reservation record;
BEGIN
    IF OLD.status IS NOT DISTINCT FROM NEW.status THEN
        RETURN NEW;
    END IF;

    IF NEW.status = 'cancelled'::public.order_status THEN

        FOR v_reservation IN
            SELECT *
            FROM public.order_inventory_reservations
            WHERE order_id = NEW.id
              AND released_at IS NULL
              AND consumed_at IS NULL
            ORDER BY id
            FOR UPDATE
        LOOP
            IF v_reservation.inventory_id IS NOT NULL THEN

                UPDATE public.inventory
                SET reserved_quantity = reserved_quantity - v_reservation.quantity,
                    updated_at = now()
                WHERE id = v_reservation.inventory_id
                  AND reserved_quantity >= v_reservation.quantity;

                IF NOT FOUND THEN
                    RAISE EXCEPTION 'Inventory reservation release failed';
                END IF;

            ELSE

                UPDATE public.branch_flower_inventory
                SET reserved_quantity = reserved_quantity - v_reservation.quantity,
                    updated_at = now()
                WHERE id = v_reservation.flower_inventory_id
                  AND reserved_quantity >= v_reservation.quantity;

                IF NOT FOUND THEN
                    RAISE EXCEPTION 'Flower inventory reservation release failed';
                END IF;

            END IF;

            UPDATE public.order_inventory_reservations
            SET released_at = now()
            WHERE id = v_reservation.id;

        END LOOP;

    ELSIF NEW.status = 'delivered'::public.order_status THEN

        FOR v_reservation IN
            SELECT *
            FROM public.order_inventory_reservations
            WHERE order_id = NEW.id
              AND released_at IS NULL
              AND consumed_at IS NULL
            ORDER BY id
            FOR UPDATE
        LOOP
            IF v_reservation.inventory_id IS NOT NULL THEN

                UPDATE public.inventory
                SET quantity = quantity - v_reservation.quantity,
                    reserved_quantity = reserved_quantity - v_reservation.quantity,
                    updated_at = now()
                WHERE id = v_reservation.inventory_id
                  AND quantity >= v_reservation.quantity
                  AND reserved_quantity >= v_reservation.quantity;

                IF NOT FOUND THEN
                    RAISE EXCEPTION 'Inventory consumption failed';
                END IF;

            ELSE

                UPDATE public.branch_flower_inventory
                SET quantity = quantity - v_reservation.quantity,
                    reserved_quantity = reserved_quantity - v_reservation.quantity,
                    updated_at = now()
                WHERE id = v_reservation.flower_inventory_id
                  AND quantity >= v_reservation.quantity
                  AND reserved_quantity >= v_reservation.quantity;

                IF NOT FOUND THEN
                    RAISE EXCEPTION 'Flower inventory consumption failed';
                END IF;

            END IF;

            UPDATE public.order_inventory_reservations
            SET consumed_at = now()
            WHERE id = v_reservation.id;

        END LOOP;

    END IF;

    RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION private.validate_order_status_transition()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_allowed boolean := false;
BEGIN
  IF NEW.status IS NOT DISTINCT FROM OLD.status THEN
    RETURN NEW;
  END IF;

  IF NOT private.is_admin() THEN
    RAISE EXCEPTION USING
      ERRCODE = '42501',
      MESSAGE = 'admin_required';
  END IF;

  v_allowed := CASE
    WHEN OLD.status = 'pending' AND NEW.status IN ('confirmed', 'cancelled')
      THEN true
    WHEN OLD.status = 'confirmed' AND NEW.status IN ('preparing', 'cancelled')
      THEN true
    WHEN OLD.status = 'preparing' AND NEW.status = 'ready'
      THEN true
    WHEN OLD.status = 'ready' AND NEW.status = 'out_for_delivery'
      THEN true
    WHEN OLD.status = 'out_for_delivery' AND NEW.status = 'delivered'
      THEN true
    ELSE false
  END;

  IF NOT v_allowed THEN
    RAISE EXCEPTION USING
      ERRCODE = '22023',
      MESSAGE = 'invalid_order_status_transition',
      DETAIL = OLD.status::text || ' -> ' || NEW.status::text;
  END IF;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION private.validate_product_addon()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if exists (
    select 1
    from public.product_variants v
    where v.id = new.addon_variant_id
      and v.product_id = new.product_id
  ) then
    raise exception 'A product cannot be its own add-on';
  end if;

  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.admin_create_order(p_customer_id uuid, p_address jsonb, p_items jsonb, p_checkout_key uuid, p_delivery_date date, p_delivery_time_slot text, p_customer_notes text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
end $function$;

CREATE OR REPLACE FUNCTION public.admin_set_order_fulfillment(p_order_id uuid, p_fulfillment_type text, p_delivery_fee numeric, p_pickup_branch_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.admin_update_order_status(p_order_id uuid, p_new_status order_status, p_note text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_order public.orders%ROWTYPE;
BEGIN
  IF auth.uid() IS NULL OR NOT private.is_admin() THEN
    RAISE EXCEPTION USING
      ERRCODE = '42501',
      MESSAGE = 'admin_required';
  END IF;

  IF p_order_id IS NULL OR p_new_status IS NULL THEN
    RAISE EXCEPTION USING
      ERRCODE = '22023',
      MESSAGE = 'invalid_arguments';
  END IF;

  PERFORM pg_catalog.set_config(
    'app.order_status_note',
    coalesce(pg_catalog.btrim(p_note), ''),
    true
  );

  UPDATE public.orders
  SET status = p_new_status
  WHERE id = p_order_id
  RETURNING * INTO v_order;

  IF NOT FOUND THEN
    RAISE EXCEPTION USING
      ERRCODE = 'P0002',
      MESSAGE = 'order_not_found';
  END IF;

  RETURN pg_catalog.jsonb_build_object(
    'success', true,
    'order_id', v_order.id,
    'status', v_order.status
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.checkout_cart(p_cart_id uuid, p_address_id uuid, p_checkout_key uuid, p_delivery_date date, p_delivery_time_slot text, p_customer_notes text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_customer_id uuid;
    v_cart record;
    v_address record;
    v_existing_order record;
    v_line record;

    v_order_id uuid;
    v_order_number text;

    v_subtotal numeric(12,2) := 0;
    v_delivery_fee numeric(12,2) := 0;
    v_total numeric(12,2) := 0;

    v_base_price numeric(12,2);
    v_options_price numeric(12,2);
    v_flowers_price numeric(12,2);
    v_addons_price numeric(12,2);
    v_unit_price numeric(12,2);
    v_line_total numeric(12,2);

    v_item_id uuid;
    v_stock record;
    v_stock_row record;

    v_has_items boolean := false;
BEGIN

    -- -----------------------------------------------------
    -- Authentication and input validation
    -- -----------------------------------------------------

    v_customer_id := auth.uid();

    IF v_customer_id IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    IF p_cart_id IS NULL
       OR p_address_id IS NULL
       OR p_checkout_key IS NULL THEN
        RAISE EXCEPTION 'Missing checkout information';
    END IF;

    IF p_delivery_date IS NULL
       OR NULLIF(trim(p_delivery_time_slot), '') IS NULL THEN
        RAISE EXCEPTION 'Delivery date and time slot are required';
    END IF;

    -- -----------------------------------------------------
    -- Idempotency: return an existing order for this key
    -- -----------------------------------------------------

    SELECT id, order_number, total_egp
    INTO v_existing_order
    FROM public.orders
    WHERE customer_id = v_customer_id
      AND checkout_key = p_checkout_key;

    IF FOUND THEN
        RETURN jsonb_build_object(
            'success', true,
            'existing', true,
            'order_id', v_existing_order.id,
            'order_number', v_existing_order.order_number,
            'total_egp', v_existing_order.total_egp
        );
    END IF;

    -- -----------------------------------------------------
    -- Lock and validate cart
    -- -----------------------------------------------------

    SELECT *
    INTO v_cart
    FROM public.carts
    WHERE id = p_cart_id
      AND customer_id = v_customer_id
      AND is_active = true
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active customer cart not found';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.branches
        WHERE id = v_cart.branch_id
          AND is_active = true
    ) THEN
        RAISE EXCEPTION 'Selected branch is not active';
    END IF;

    -- -----------------------------------------------------
    -- Validate customer address and delivery zone
    -- -----------------------------------------------------

    SELECT
        a.*,
        z.delivery_fee_egp,
        z.minimum_order_egp,
        z.branch_id AS zone_branch_id
    INTO v_address
    FROM public.customer_addresses a
    JOIN public.delivery_zones z
      ON z.id = a.zone_id
    WHERE a.id = p_address_id
      AND a.customer_id = v_customer_id
      AND z.is_active = true
    FOR SHARE OF a, z;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Valid customer delivery address and zone are required';
    END IF;

    IF v_address.zone_branch_id <> v_cart.branch_id THEN
        RAISE EXCEPTION 'Delivery zone does not belong to the cart branch';
    END IF;

    v_delivery_fee := v_address.delivery_fee_egp;

    -- -----------------------------------------------------
    -- Validate cart is not empty
    -- -----------------------------------------------------

    IF NOT EXISTS (
        SELECT 1
        FROM public.cart_items
        WHERE cart_id = v_cart.id
    ) THEN
        RAISE EXCEPTION 'Cart is empty';
    END IF;

    -- -----------------------------------------------------
    -- Validate all cart lines and calculate server prices
    -- -----------------------------------------------------

    FOR v_line IN
        SELECT
            ci.*,
            p.name_ar AS product_name_ar,
            p.name_en AS product_name_en,
            p.is_active AS product_is_active,
            p.allow_customization,
            pv.name_ar AS variant_name_ar,
            pv.name_en AS variant_name_en,
            pv.sku,
            pv.price_egp,
            pv.is_active AS variant_is_active,
            pv.product_id AS variant_product_id
        FROM public.cart_items ci
        JOIN public.products p
          ON p.id = ci.product_id
        JOIN public.product_variants pv
          ON pv.id = ci.variant_id
        WHERE ci.cart_id = v_cart.id
        ORDER BY ci.id
    LOOP

        v_has_items := true;

        IF NOT v_line.product_is_active
           OR NOT v_line.variant_is_active
           OR v_line.variant_product_id <> v_line.product_id THEN
            RAISE EXCEPTION 'A cart product or variant is unavailable';
        END IF;

        v_base_price := v_line.price_egp;

        -- Validate selected options belong to this product.
        IF EXISTS (
            SELECT 1
            FROM public.cart_item_options cio
            JOIN public.product_options po
              ON po.id = cio.option_id
            JOIN public.product_option_groups pog
              ON pog.id = po.group_id
            WHERE cio.cart_item_id = v_line.id
              AND (
                  pog.product_id <> v_line.product_id
                  OR NOT pog.is_active
                  OR NOT po.is_active
              )
        ) THEN
            RAISE EXCEPTION 'Invalid or unavailable product option';
        END IF;

        -- Validate required and maximum option selections.
        IF EXISTS (
            SELECT 1
            FROM public.product_option_groups pog
            WHERE pog.product_id = v_line.product_id
              AND pog.is_active = true
              AND (
                  (
                      SELECT count(*)
                      FROM public.cart_item_options cio
                      JOIN public.product_options po
                        ON po.id = cio.option_id
                      WHERE cio.cart_item_id = v_line.id
                        AND po.group_id = pog.id
                        AND po.is_active = true
                  ) < GREATEST(
                      pog.min_selections,
                      CASE WHEN pog.is_required THEN 1 ELSE 0 END
                  )
                  OR
                  (
                      SELECT count(*)
                      FROM public.cart_item_options cio
                      JOIN public.product_options po
                        ON po.id = cio.option_id
                      WHERE cio.cart_item_id = v_line.id
                        AND po.group_id = pog.id
                        AND po.is_active = true
                  ) > pog.max_selections
              )
        ) THEN
            RAISE EXCEPTION 'Product option selection requirements are not met';
        END IF;

        SELECT COALESCE(SUM(po.price_delta_egp), 0)
        INTO v_options_price
        FROM public.cart_item_options cio
        JOIN public.product_options po
          ON po.id = cio.option_id
        JOIN public.product_option_groups pog
          ON pog.id = po.group_id
        WHERE cio.cart_item_id = v_line.id
          AND po.is_active = true
          AND pog.is_active = true;

        -- -------------------------------------------------
        -- Validate customizable flowers
        -- -------------------------------------------------

        IF NOT v_line.allow_customization
           AND EXISTS (
               SELECT 1
               FROM public.cart_item_flowers
               WHERE cart_item_id = v_line.id
           ) THEN
            RAISE EXCEPTION 'This product does not allow flower customization';
        END IF;

        IF EXISTS (
            SELECT 1
            FROM public.cart_item_flowers cif
            LEFT JOIN public.product_flower_options pfo
              ON pfo.product_id = v_line.product_id
             AND pfo.flower_type_id = cif.flower_type_id
             AND pfo.is_active = true
            JOIN public.flower_types ft
              ON ft.id = cif.flower_type_id
            WHERE cif.cart_item_id = v_line.id
              AND (
                  pfo.id IS NULL
                  OR NOT ft.is_active
                  OR cif.quantity < pfo.min_quantity
                  OR cif.quantity > pfo.max_quantity
              )
        ) THEN
            RAISE EXCEPTION 'Invalid flower selection or quantity';
        END IF;

        -- Every active flower option with a minimum quantity
        -- must be satisfied.
        IF v_line.allow_customization AND EXISTS (
            SELECT 1
            FROM public.product_flower_options pfo
            LEFT JOIN public.cart_item_flowers cif
              ON cif.cart_item_id = v_line.id
             AND cif.flower_type_id = pfo.flower_type_id
            WHERE pfo.product_id = v_line.product_id
              AND pfo.is_active = true
              AND COALESCE(cif.quantity, 0) < pfo.min_quantity
        ) THEN
            RAISE EXCEPTION 'Required flower quantities are missing';
        END IF;

        SELECT COALESCE(
            SUM(
                COALESCE(pfo.price_override_egp, ft.base_price_egp)
                * cif.quantity
            ),
            0
        )
        INTO v_flowers_price
        FROM public.cart_item_flowers cif
        JOIN public.product_flower_options pfo
          ON pfo.product_id = v_line.product_id
         AND pfo.flower_type_id = cif.flower_type_id
         AND pfo.is_active = true
        JOIN public.flower_types ft
          ON ft.id = cif.flower_type_id
        WHERE cif.cart_item_id = v_line.id;

        -- -------------------------------------------------
        -- Validate add-ons
        -- -------------------------------------------------

        IF EXISTS (
            SELECT 1
            FROM public.cart_item_addons cia
            JOIN public.product_variants av
              ON av.id = cia.addon_variant_id
            JOIN public.products ap
              ON ap.id = av.product_id
            LEFT JOIN public.product_addons pa
              ON pa.product_id = v_line.product_id
             AND pa.addon_variant_id = cia.addon_variant_id
             AND pa.is_active = true
            WHERE cia.cart_item_id = v_line.id
              AND (
                  pa.product_id IS NULL
                  OR NOT av.is_active
                  OR NOT ap.is_active
                  OR cia.quantity > pa.max_quantity
              )
        ) THEN
            RAISE EXCEPTION 'Invalid or unavailable product add-on';
        END IF;

        SELECT COALESCE(
            SUM(
                COALESCE(pa.price_override_egp, av.price_egp)
                * cia.quantity
            ),
            0
        )
        INTO v_addons_price
        FROM public.cart_item_addons cia
        JOIN public.product_addons pa
          ON pa.product_id = v_line.product_id
         AND pa.addon_variant_id = cia.addon_variant_id
         AND pa.is_active = true
        JOIN public.product_variants av
          ON av.id = cia.addon_variant_id
        WHERE cia.cart_item_id = v_line.id;

        -- -------------------------------------------------
        -- Calculate authoritative line price
        -- -------------------------------------------------

        v_unit_price := ROUND(
            v_base_price
            + v_options_price
            + v_flowers_price
            + v_addons_price,
            2
        );

        v_line_total := ROUND(
            v_unit_price * v_line.quantity,
            2
        );

        v_subtotal := v_subtotal + v_line_total;

    END LOOP;

    IF NOT v_has_items THEN
        RAISE EXCEPTION 'Cart is empty';
    END IF;

    v_subtotal := ROUND(v_subtotal, 2);

    IF v_subtotal < v_address.minimum_order_egp THEN
        RAISE EXCEPTION
            'Order is below the delivery zone minimum. Minimum: % EGP',
            v_address.minimum_order_egp;
    END IF;

    v_total := ROUND(v_subtotal + v_delivery_fee, 2);

    -- -----------------------------------------------------
    -- Create order using server-calculated values
    -- -----------------------------------------------------

    INSERT INTO public.orders (
        customer_id,
        branch_id,
        address_id,
        checkout_key,
        status,
        payment_method,
        payment_status,
        subtotal_egp,
        delivery_fee_egp,
        discount_egp,
        total_egp,
        recipient_name,
        recipient_phone,
        delivery_city,
        delivery_district,
        delivery_street,
        delivery_building,
        delivery_floor,
        delivery_apartment,
        delivery_landmark,
        delivery_notes,
        delivery_date,
        delivery_time_slot,
        customer_notes
    )
    VALUES (
        v_customer_id,
        v_cart.branch_id,
        v_address.id,
        p_checkout_key,
        'pending'::public.order_status,
        'cash_on_delivery'::public.payment_method,
        'pending'::public.payment_status,
        v_subtotal,
        v_delivery_fee,
        0,
        v_total,
        v_address.recipient_name,
        v_address.recipient_phone,
        v_address.city,
        v_address.district,
        v_address.street,
        v_address.building,
        v_address.floor,
        v_address.apartment,
        v_address.landmark,
        v_address.delivery_notes,
        p_delivery_date,
        trim(p_delivery_time_slot),
        p_customer_notes
    )
    RETURNING id, order_number
    INTO v_order_id, v_order_number;

    -- -----------------------------------------------------
    -- Reserve product and add-on variant stock
    -- -----------------------------------------------------

    FOR v_stock IN
        SELECT
            required.variant_id,
            SUM(required.required_quantity)::integer AS required_quantity
        FROM (
            SELECT
                ci.variant_id,
                ci.quantity AS required_quantity
            FROM public.cart_items ci
            WHERE ci.cart_id = v_cart.id

            UNION ALL

            SELECT
                cia.addon_variant_id,
                cia.quantity * ci.quantity
            FROM public.cart_items ci
            JOIN public.cart_item_addons cia
              ON cia.cart_item_id = ci.id
            WHERE ci.cart_id = v_cart.id
        ) required
        GROUP BY required.variant_id
        ORDER BY required.variant_id
    LOOP

        SELECT id, quantity, reserved_quantity
        INTO v_stock_row
        FROM public.inventory
        WHERE branch_id = v_cart.branch_id
          AND variant_id = v_stock.variant_id
        FOR UPDATE;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Inventory record is missing for variant %',
                v_stock.variant_id;
        END IF;

        IF v_stock_row.quantity - v_stock_row.reserved_quantity
           < v_stock.required_quantity THEN
            RAISE EXCEPTION 'Insufficient variant stock for variant %',
                v_stock.variant_id;
        END IF;

        UPDATE public.inventory
        SET reserved_quantity = reserved_quantity + v_stock.required_quantity,
            updated_at = now()
        WHERE id = v_stock_row.id;

        INSERT INTO public.order_inventory_reservations (
            order_id,
            inventory_id,
            quantity
        )
        VALUES (
            v_order_id,
            v_stock_row.id,
            v_stock.required_quantity
        );

    END LOOP;

    -- -----------------------------------------------------
    -- Reserve flower stock:
    -- fixed product components + custom flower selections
    -- -----------------------------------------------------

    FOR v_stock IN
        SELECT
            required.flower_type_id,
            SUM(required.required_quantity)::integer AS required_quantity
        FROM (
            SELECT
                pc.flower_type_id,
                pc.quantity_per_unit * ci.quantity AS required_quantity
            FROM public.cart_items ci
            JOIN public.product_components pc
              ON pc.product_id = ci.product_id
            WHERE ci.cart_id = v_cart.id

            UNION ALL

            SELECT
                cif.flower_type_id,
                cif.quantity * ci.quantity
            FROM public.cart_items ci
            JOIN public.cart_item_flowers cif
              ON cif.cart_item_id = ci.id
            WHERE ci.cart_id = v_cart.id
        ) required
        GROUP BY required.flower_type_id
        ORDER BY required.flower_type_id
    LOOP

        SELECT id, quantity, reserved_quantity
        INTO v_stock_row
        FROM public.branch_flower_inventory
        WHERE branch_id = v_cart.branch_id
          AND flower_type_id = v_stock.flower_type_id
        FOR UPDATE;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Flower inventory record is missing for flower %',
                v_stock.flower_type_id;
        END IF;

        IF v_stock_row.quantity - v_stock_row.reserved_quantity
           < v_stock.required_quantity THEN
            RAISE EXCEPTION 'Insufficient flower stock for flower %',
                v_stock.flower_type_id;
        END IF;

        UPDATE public.branch_flower_inventory
        SET reserved_quantity = reserved_quantity + v_stock.required_quantity,
            updated_at = now()
        WHERE id = v_stock_row.id;

        INSERT INTO public.order_inventory_reservations (
            order_id,
            flower_inventory_id,
            quantity
        )
        VALUES (
            v_order_id,
            v_stock_row.id,
            v_stock.required_quantity
        );

    END LOOP;

    -- -----------------------------------------------------
    -- Create order item snapshots
    -- -----------------------------------------------------

    FOR v_line IN
        SELECT
            ci.*,
            p.name_ar AS product_name_ar,
            p.name_en AS product_name_en,
            pv.name_ar AS variant_name_ar,
            pv.name_en AS variant_name_en,
            pv.sku,
            pv.price_egp
        FROM public.cart_items ci
        JOIN public.products p
          ON p.id = ci.product_id
        JOIN public.product_variants pv
          ON pv.id = ci.variant_id
        WHERE ci.cart_id = v_cart.id
        ORDER BY ci.id
    LOOP

        SELECT COALESCE(SUM(po.price_delta_egp), 0)
        INTO v_options_price
        FROM public.cart_item_options cio
        JOIN public.product_options po
          ON po.id = cio.option_id
        JOIN public.product_option_groups pog
          ON pog.id = po.group_id
        WHERE cio.cart_item_id = v_line.id
          AND po.is_active = true
          AND pog.is_active = true;

        SELECT COALESCE(
            SUM(
                COALESCE(pfo.price_override_egp, ft.base_price_egp)
                * cif.quantity
            ),
            0
        )
        INTO v_flowers_price
        FROM public.cart_item_flowers cif
        JOIN public.product_flower_options pfo
          ON pfo.product_id = v_line.product_id
         AND pfo.flower_type_id = cif.flower_type_id
        JOIN public.flower_types ft
          ON ft.id = cif.flower_type_id
        WHERE cif.cart_item_id = v_line.id;

        SELECT COALESCE(
            SUM(
                COALESCE(pa.price_override_egp, av.price_egp)
                * cia.quantity
            ),
            0
        )
        INTO v_addons_price
        FROM public.cart_item_addons cia
        JOIN public.product_addons pa
          ON pa.product_id = v_line.product_id
         AND pa.addon_variant_id = cia.addon_variant_id
        JOIN public.product_variants av
          ON av.id = cia.addon_variant_id
        WHERE cia.cart_item_id = v_line.id;

        v_unit_price := ROUND(
            v_line.price_egp
            + v_options_price
            + v_flowers_price
            + v_addons_price,
            2
        );

        v_line_total := ROUND(v_unit_price * v_line.quantity, 2);

        INSERT INTO public.order_items (
            order_id,
            product_id,
            variant_id,
            product_name_ar,
            product_name_en,
            variant_name_ar,
            variant_name_en,
            sku,
            unit_price_egp,
            quantity,
            line_total_egp,
            gift_message,
            gift_wrap,
            hide_price
        )
        VALUES (
            v_order_id,
            v_line.product_id,
            v_line.variant_id,
            v_line.product_name_ar,
            v_line.product_name_en,
            v_line.variant_name_ar,
            v_line.variant_name_en,
            v_line.sku,
            v_unit_price,
            v_line.quantity,
            v_line_total,
            v_line.gift_message,
            v_line.gift_wrap,
            v_line.hide_price
        )
        RETURNING id INTO v_item_id;

        -- Option snapshots
        INSERT INTO public.order_item_options (
            order_item_id,
            option_name_ar,
            option_name_en,
            price_delta_egp
        )
        SELECT
            v_item_id,
            po.name_ar,
            po.name_en,
            po.price_delta_egp
        FROM public.cart_item_options cio
        JOIN public.product_options po
          ON po.id = cio.option_id
        JOIN public.product_option_groups pog
          ON pog.id = po.group_id
        WHERE cio.cart_item_id = v_line.id
          AND po.is_active = true
          AND pog.is_active = true;

        -- Flower snapshots
        INSERT INTO public.order_item_flowers (
            order_item_id,
            flower_name_ar,
            flower_name_en,
            quantity,
            unit_price_egp
        )
        SELECT
            v_item_id,
            ft.name_ar,
            ft.name_en,
            cif.quantity,
            COALESCE(pfo.price_override_egp, ft.base_price_egp)
        FROM public.cart_item_flowers cif
        JOIN public.product_flower_options pfo
          ON pfo.product_id = v_line.product_id
         AND pfo.flower_type_id = cif.flower_type_id
        JOIN public.flower_types ft
          ON ft.id = cif.flower_type_id
        WHERE cif.cart_item_id = v_line.id;

        -- Add-on snapshots
        INSERT INTO public.order_item_addons (
            order_item_id,
            addon_name_ar,
            addon_name_en,
            quantity,
            unit_price_egp
        )
        SELECT
            v_item_id,
            ap.name_ar,
            ap.name_en,
            cia.quantity,
            COALESCE(pa.price_override_egp, av.price_egp)
        FROM public.cart_item_addons cia
        JOIN public.product_addons pa
          ON pa.product_id = v_line.product_id
         AND pa.addon_variant_id = cia.addon_variant_id
        JOIN public.product_variants av
          ON av.id = cia.addon_variant_id
        JOIN public.products ap
          ON ap.id = av.product_id
        WHERE cia.cart_item_id = v_line.id;

    END LOOP;

    -- -----------------------------------------------------
    -- Initial order status history
    -- -----------------------------------------------------

    INSERT INTO public.order_status_history (
        order_id,
        old_status,
        new_status,
        changed_by,
        note
    )
    VALUES (
        v_order_id,
        NULL,
        'pending'::public.order_status,
        v_customer_id,
        'Order created through secure checkout'
    );

    -- -----------------------------------------------------
    -- Clear cart only after all operations succeed
    -- -----------------------------------------------------

    DELETE FROM public.cart_items
    WHERE cart_id = v_cart.id;

    UPDATE public.carts
    SET is_active = false,
        updated_at = now()
    WHERE id = v_cart.id;

    RETURN jsonb_build_object(
        'success', true,
        'existing', false,
        'order_id', v_order_id,
        'order_number', v_order_number,
        'subtotal_egp', v_subtotal,
        'delivery_fee_egp', v_delivery_fee,
        'total_egp', v_total,
        'currency', 'EGP',
        'payment_method', 'cash_on_delivery'
    );

END;
$function$;

CREATE OR REPLACE FUNCTION public.dispatch_fcm_push()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_secret text;
begin
  select decrypted_secret into v_secret
  from vault.decrypted_secrets
  where name = 'fcm_webhook_secret'
  limit 1;

  perform net.http_post(
    url := 'https://kdkgkkoscqexgegrukez.supabase.co/functions/v1/send-push',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-webhook-secret', coalesce(v_secret, '')
    ),
    body := jsonb_build_object('record', to_jsonb(new)),
    timeout_milliseconds := 15000
  );
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.get_fcm_secret(p_name text)
 RETURNS text
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select decrypted_secret from vault.decrypted_secrets where name = p_name limit 1;
$function$;

CREATE OR REPLACE FUNCTION public.notify_order_events()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.register_device_token(p_token text, p_platform text DEFAULT 'android'::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;
  insert into public.device_tokens (user_id, token, platform)
  values (auth.uid(), p_token, p_platform)
  on conflict (token) do update
    set user_id = auth.uid(),
        platform = excluded.platform,
        updated_at = now();
end;
$function$;
