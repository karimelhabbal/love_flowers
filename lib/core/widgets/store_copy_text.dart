import 'package:flutter/material.dart';

import '../../app/di/injection_container.dart' as di;
import '../../app/localization/app_strings.dart';
import '../../features/catalog/domain/services/store_copy.dart';

/// Text backed by an editable `content_blocks` row.
///
/// Admin saves call [StoreCopy.load] so every mounted [CopyText] refreshes.
/// The fallback keeps the UI identical when the row is missing or offline.
class CopyText extends StatelessWidget {
  const CopyText(
    this.blockKey,
    this.fallback, {
    super.key,
    this.title = false,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String blockKey;
  final String fallback;
  final bool title;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final plain = Text(
      fallback,
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
    if (!di.sl.isRegistered<StoreCopy>()) return plain;
    final copy = di.sl<StoreCopy>();
    return ValueListenableBuilder<int>(
      valueListenable: copy.revision,
      builder: (context, _, _) => Text(
        copy.text(blockKey, fallback, isArabic: s.isArabic, title: title),
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      ),
    );
  }
}

/// Freshness badge whose day count follows store_settings.
class FreshnessText extends StatelessWidget {
  const FreshnessText({super.key, this.style});

  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (!di.sl.isRegistered<StoreCopy>()) {
      return Text(s.t('freshnessGuarantee'), style: style);
    }
    final copy = di.sl<StoreCopy>();
    return ValueListenableBuilder<int>(
      valueListenable: copy.revision,
      builder: (context, _, _) => Text(
        copy.freshnessLabel(s.isArabic),
        style: style,
      ),
    );
  }
}
