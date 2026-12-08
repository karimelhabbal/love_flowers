-- Let a signed-in customer delete their own notifications.
--
-- The app already had select and update policies for the owner, but no delete
-- policy, so the delete button/swipe would have failed with RLS on production.
-- `notification_deliveries` references notifications ON DELETE CASCADE, so the
-- delivery bookkeeping row goes away with its notification.
drop policy if exists notifications_owner_delete on public.notifications;
create policy notifications_owner_delete
  on public.notifications
  for delete
  to authenticated
  using (customer_id = (select auth.uid()));
