import 'package:flutter/material.dart';

import '../../core/widgets/store_copy_text.dart';
import '../localization/app_strings.dart';

/// About / Privacy / Contact pages. Owners edit the body from the dashboard;
/// AppStrings remains the offline fallback.
class InfoPage extends StatelessWidget {
  const InfoPage({super.key, required this.kind});

  final String kind;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final titleKey = switch (kind) {
      'privacy' => 'privacy',
      'contact' => 'contactUs',
      _ => 'aboutUs',
    };
    final bodyKey = switch (kind) {
      'privacy' => 'privacyBody',
      'contact' => 'contactBody',
      _ => 'aboutBody',
    };
    final blockKey = switch (kind) {
      'privacy' => 'privacy_body',
      'contact' => 'contact_body',
      _ => 'about_body',
    };
    return Scaffold(
      appBar: AppBar(title: Text(s.t(titleKey))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: CopyText(
            blockKey,
            s.t(bodyKey),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ),
    );
  }
}
