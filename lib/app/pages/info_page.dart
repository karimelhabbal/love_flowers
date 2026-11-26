import 'package:flutter/material.dart';

import '../localization/app_strings.dart';

/// Simple, honest static pages for About / Privacy / Contact.
/// Content comes from AppStrings, not from fake backend data.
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
    return Scaffold(
      appBar: AppBar(title: Text(s.t(titleKey))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Text(s.t(bodyKey), style: Theme.of(context).textTheme.bodyLarge),
        ),
      ),
    );
  }
}
