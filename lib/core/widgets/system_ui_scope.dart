import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Applies the Android navigation/gesture bar inset exactly once for the
/// whole app and keeps the system icons readable in both themes.
///
/// Flutter pages draw edge-to-edge on modern Android. Wrapping only some
/// scaffolds in `SafeArea` leaves other screens (forms, admin pages, bottom
/// action bars) underneath the navigation buttons. This widget lives in
/// `MaterialApp.builder`, reserves the bottom inset once, and clears it from
/// the descendant `MediaQuery` so individual pages cannot add it a second
/// time. `viewInsets` (the keyboard) is deliberately left untouched.
class SystemUiScope extends StatelessWidget {
  const SystemUiScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final brightness = Theme.of(context).brightness;
    final dark = brightness == Brightness.dark;
    final bottomInset = media.padding.bottom;

    final scoped = AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: child,
    );

    if (bottomInset <= 0) return scoped;

    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: MediaQuery(
        data: media.copyWith(
          padding: media.padding.copyWith(bottom: 0),
          viewPadding: media.viewPadding.copyWith(bottom: 0),
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: scoped,
        ),
      ),
    );
  }
}
