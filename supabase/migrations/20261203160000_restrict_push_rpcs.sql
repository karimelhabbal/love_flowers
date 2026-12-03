-- The FCM helpers are trigger functions. Nobody calls them through PostgREST.
--
-- Production currently grants EXECUTE on both to PUBLIC (and therefore anon)
-- and to authenticated. Trigger firing does not require EXECUTE, so those
-- grants only widen the surface for no functional gain. Keep EXECUTE for the
-- service_role so an operator can still invoke them deliberately.
--
-- This is defence in depth, not a known exploit: PostgreSQL rejects a direct
-- call to a trigger-returning function even when EXECUTE is granted.

begin;

revoke all on function public.dispatch_fcm_push() from public, anon, authenticated;
revoke all on function public.notify_order_events() from public, anon, authenticated;

grant execute on function public.dispatch_fcm_push() to service_role;
grant execute on function public.notify_order_events() to service_role;

notify pgrst, 'reload schema';

commit;
