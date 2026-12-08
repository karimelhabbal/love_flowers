import 'package:flutter/material.dart';

import '../../core/widgets/store_copy_text.dart';
import '../localization/app_strings.dart';

/// Privacy page. Owners edit the body from the dashboard; AppStrings remains
/// the offline fallback.
///
/// The old About page lived here too. It was removed from the app, so this
/// screen now only renders the privacy text.
class InfoPage extends StatelessWidget {
  const InfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('privacy'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: CopyText(
            'privacy_body',
            s.t('privacyBody'),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ),
    );
  }
}
