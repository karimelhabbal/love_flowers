import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../localization/app_strings.dart';

/// Asks the customer before the app is closed.
///
/// Android closes the whole task when the back button is pressed on the last
/// route, which used to happen on any screen reached with `go()` (checkout,
/// order details, a notification deep link). Both the tab shell and the screens
/// outside it call this instead of exiting silently.
Future<bool> confirmAppExit(BuildContext context) async {
  final s = AppStrings.read(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(s.t('exitAppTitle')),
      content: Text(s.t('exitAppMessage')),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(s.t('cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(s.t('exit')),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;
  await SystemNavigator.pop();
  return true;
}

/// Keeps the back button inside the app for screens that are not part of the
/// tab shell.
///
/// Order of intent: go back one step when there is a step to go back to, else
/// land on [fallback] (home for customers, the dashboard for the owner), and
/// only offer to quit when the fallback itself is the current screen.
class BackGuard extends StatelessWidget {
  const BackGuard({super.key, required this.child, this.fallback = '/home'});

  final Widget child;
  final String fallback;

  static String _normalize(String path) =>
      path.length > 1 && path.endsWith('/')
      ? path.substring(0, path.length - 1)
      : path;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final router = GoRouter.of(context);
        if (router.canPop()) {
          router.pop();
          return;
        }
        final path = _normalize(GoRouterState.of(context).uri.path);
        if (path == _normalize(fallback)) {
          await confirmAppExit(context);
          return;
        }
        router.go(fallback);
      },
      child: child,
    );
  }
}
