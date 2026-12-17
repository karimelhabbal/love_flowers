import 'package:flutter_web_plugins/url_strategy.dart';

/// Clean URLs (`/admin`, `/product/:id`) instead of `/#/admin`.
///
/// The hosting rewrite in `web/.htaccess` serves `index.html` for these paths
/// so a refresh or a direct link reaches GoRouter instead of a 404.
void configurePathUrlStrategy() => usePathUrlStrategy();
