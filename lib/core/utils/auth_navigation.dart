import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_strings.dart';

/// The post-authentication destination for a role.
///
/// Admins always land in the control room; customers return to the safe
/// in-app route that required login, or the storefront.
String landingPathForRole({required bool isAdmin, String? returnPath}) {
  if (isAdmin) return '/admin';
  if (returnPath != null &&
      returnPath.startsWith('/') &&
      !returnPath.startsWith('//')) {
    return returnPath;
  }
  return '/home';
}

/// Explains why sign-in is required and returns the user to this screen after
/// a successful login.
void goToLogin(BuildContext context, {String? returnTo}) {
  final s = AppStrings.read(context);
  final then = returnTo ?? GoRouterState.of(context).uri.toString();
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(s.t('loginToContinue'))));
  context.go('/login?then=${Uri.encodeComponent(then)}');
}
