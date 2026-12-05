import 'package:flutter/foundation.dart';

import '../../../../core/error/result.dart';
import '../entities/store_content.dart';
import '../entities/store_settings.dart';
import '../repositories/catalog_repository.dart';

/// Shared, read-only cache of the copy the owner edits in the dashboard.
///
/// The storefront screens fall back to AppStrings when a block is missing, so
/// older installs and offline launches keep working. [revision] lets widgets
/// rebuild after an admin save without each screen owning a network call.
class StoreCopy {
  StoreCopy(this._repository);

  final CatalogRepository _repository;

  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  Map<String, StoreContentEntity> _blocks = const {};
  StoreSettingsEntity _settings = const StoreSettingsEntity();

  StoreSettingsEntity get settings => _settings;

  int get freshnessDays => _settings.freshnessGuaranteeDays;

  Future<void> load() async {
    final results = await Future.wait<Object>([
      _repository.getStoreContent(),
      _repository.getStoreSettings(),
    ]);
    _blocks = results[0] as Map<String, StoreContentEntity>;
    final settings = results[1] as Result<StoreSettingsEntity>;
    _settings = settings.valueOrNull ?? _settings;
    revision.value++;
  }

  /// Resolves one editable block, applying the {days} token from store settings.
  String text(
    String key,
    String fallback, {
    required bool isArabic,
    bool title = false,
  }) {
    final block = _blocks[key];
    if (block == null) return fallback;
    final value = switch ((isArabic, title)) {
      (true, true) => block.titleAr,
      (true, false) => block.bodyAr,
      (false, true) => block.titleEn,
      (false, false) => block.bodyEn,
    };
    if (value.trim().isEmpty) return fallback;
    return value.replaceAll('{days}', '$freshnessDays');
  }

  String freshnessLabel(bool isArabic) {
    final block = _blocks['freshness_guarantee'];
    final value = isArabic ? block?.bodyAr : block?.bodyEn;
    if (value != null && value.trim().isNotEmpty) {
      return value.replaceAll('{days}', '$freshnessDays');
    }
    return isArabic
        ? 'ضمان النضارة $freshnessDays أيام'
        : '$freshnessDays-day freshness guarantee';
  }
}
