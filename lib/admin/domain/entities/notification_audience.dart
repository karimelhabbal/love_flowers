/// Recipient selector for a manual notification.
///
/// The wire values must match `public.admin_send_notification(p_audience)`.
enum NotificationAudience {
  all('all'),
  customers('customers'),
  admins('admins'),
  selected('selected');

  const NotificationAudience(this.wireValue);

  final String wireValue;
}
