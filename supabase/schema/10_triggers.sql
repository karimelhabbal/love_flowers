-- Triggers on application tables
-- Generated from the linked Supabase project by supabase/schema/dump_schema.js
-- Triggers on platform tables (auth.users) are in 14_platform_triggers.sql.
-- Do not edit by hand: re-run the dump instead.

CREATE TRIGGER branch_flower_inventory_updated_at BEFORE UPDATE ON public.branch_flower_inventory FOR EACH ROW EXECUTE FUNCTION private.set_updated_at();
CREATE TRIGGER branches_updated_at BEFORE UPDATE ON public.branches FOR EACH ROW EXECUTE FUNCTION private.set_updated_at();
CREATE TRIGGER cart_items_updated_at BEFORE UPDATE ON public.cart_items FOR EACH ROW EXECUTE FUNCTION private.set_updated_at();
CREATE TRIGGER carts_updated_at BEFORE UPDATE ON public.carts FOR EACH ROW EXECUTE FUNCTION private.set_updated_at();
CREATE TRIGGER categories_updated_at BEFORE UPDATE ON public.categories FOR EACH ROW EXECUTE FUNCTION private.set_updated_at();
CREATE TRIGGER customer_addresses_updated_at BEFORE UPDATE ON public.customer_addresses FOR EACH ROW EXECUTE FUNCTION private.set_updated_at();
CREATE TRIGGER delivery_zones_updated_at BEFORE UPDATE ON public.delivery_zones FOR EACH ROW EXECUTE FUNCTION private.set_updated_at();
CREATE TRIGGER flower_types_updated_at BEFORE UPDATE ON public.flower_types FOR EACH ROW EXECUTE FUNCTION private.set_updated_at();
CREATE TRIGGER inventory_updated_at BEFORE UPDATE ON public.inventory FOR EACH ROW EXECUTE FUNCTION private.set_updated_at();
CREATE TRIGGER trg_dispatch_fcm_push AFTER INSERT ON public.notifications FOR EACH ROW EXECUTE FUNCTION dispatch_fcm_push();
CREATE TRIGGER orders_updated_at BEFORE UPDATE ON public.orders FOR EACH ROW EXECUTE FUNCTION private.set_updated_at();
CREATE TRIGGER trg_log_order_status_change AFTER UPDATE OF status ON public.orders FOR EACH ROW EXECUTE FUNCTION private.log_order_status_change();
CREATE TRIGGER trg_notify_order_events AFTER INSERT OR UPDATE OF status ON public.orders FOR EACH ROW EXECUTE FUNCTION notify_order_events();
CREATE TRIGGER trg_sync_order_inventory_reservations AFTER UPDATE OF status ON public.orders FOR EACH ROW EXECUTE FUNCTION private.sync_order_inventory_reservations();
CREATE TRIGGER trg_validate_order_status_transition BEFORE UPDATE OF status ON public.orders FOR EACH ROW EXECUTE FUNCTION private.validate_order_status_transition();
CREATE TRIGGER validate_product_addon_before_write BEFORE INSERT OR UPDATE ON public.product_addons FOR EACH ROW EXECUTE FUNCTION private.validate_product_addon();
CREATE TRIGGER option_groups_updated_at BEFORE UPDATE ON public.product_option_groups FOR EACH ROW EXECUTE FUNCTION private.set_updated_at();
CREATE TRIGGER variants_updated_at BEFORE UPDATE ON public.product_variants FOR EACH ROW EXECUTE FUNCTION private.set_updated_at();
CREATE TRIGGER products_updated_at BEFORE UPDATE ON public.products FOR EACH ROW EXECUTE FUNCTION private.set_updated_at();
CREATE TRIGGER profiles_updated_at BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION private.set_updated_at();
CREATE TRIGGER trg_prevent_profile_role_escalation BEFORE UPDATE OF role ON public.profiles FOR EACH ROW EXECUTE FUNCTION private.prevent_profile_role_escalation();
