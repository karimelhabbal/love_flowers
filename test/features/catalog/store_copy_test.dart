import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/core/error/result.dart';
import 'package:love_flowers/features/catalog/domain/entities/category.dart';
import 'package:love_flowers/features/catalog/domain/entities/product.dart';
import 'package:love_flowers/features/catalog/domain/entities/product_customization.dart';
import 'package:love_flowers/features/catalog/domain/entities/store_content.dart';
import 'package:love_flowers/features/catalog/domain/entities/store_location.dart';
import 'package:love_flowers/features/catalog/domain/entities/store_settings.dart';
import 'package:love_flowers/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:love_flowers/features/catalog/domain/services/store_copy.dart';

class _FakeCatalog implements CatalogRepository {
  Map<String, StoreContentEntity> blocks = const {};
  StoreSettingsEntity settings = const StoreSettingsEntity();

  @override
  Future<Map<String, StoreContentEntity>> getStoreContent() async => blocks;

  @override
  Future<Result<StoreSettingsEntity>> getStoreSettings() async => Ok(settings);

  @override
  Future<Result<List<CategoryEntity>>> getCategories({
    bool includeInactive = false,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<List<ProductEntity>>> getProducts({
    String? categoryId,
    String? query,
    ProductSort sort = ProductSort.featured,
    int limit = 60,
    int offset = 0,
    bool includeInactive = false,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<ProductEntity>> getProduct(String id) =>
      throw UnimplementedError();

  @override
  Future<Result<List<ProductEntity>>> getFeatured({int limit = 8}) =>
      throw UnimplementedError();

  @override
  Future<Result<List<ProductEntity>>> getNewArrivals({int limit = 8}) =>
      throw UnimplementedError();

  @override
  Future<Result<ProductCustomizationEntity>> getCustomization(
    String productId,
  ) =>
      throw UnimplementedError();

  @override
  Future<Result<List<Map<String, dynamic>>>> getBranches() =>
      throw UnimplementedError();

  @override
  Future<Result<StoreLocation?>> getStoreLocation() =>
      throw UnimplementedError();

  @override
  Future<Result<List<Map<String, dynamic>>>> getDeliveryZones(
    String branchId,
  ) =>
      throw UnimplementedError();
}

void main() {
  test('falls back to AppStrings copy before the first load', () {
    final copy = StoreCopy(_FakeCatalog());
    expect(copy.text('about_body', 'fallback', isArabic: true), 'fallback');
    expect(copy.freshnessDays, 7);
  });

  test('resolves bilingual blocks and the {days} token from store settings',
      () async {
    final fake = _FakeCatalog()
      ..blocks = {
        'about_body': const StoreContentEntity(
          key: 'about_body',
          bodyAr: 'عن المتجر',
          bodyEn: 'About us',
        ),
        'care_guarantee_body': const StoreContentEntity(
          key: 'care_guarantee_body',
          bodyAr: 'ضمان {days} أيام',
          bodyEn: '{days} days guarantee',
        ),
      }
      ..settings = const StoreSettingsEntity(freshnessGuaranteeDays: 10);
    final copy = StoreCopy(fake);
    var revisions = 0;
    copy.revision.addListener(() => revisions++);

    await copy.load();

    expect(copy.text('about_body', 'fallback', isArabic: true), 'عن المتجر');
    expect(copy.text('about_body', 'fallback', isArabic: false), 'About us');
    expect(
      copy.text(
        'care_guarantee_body',
        'fallback',
        isArabic: true,
      ),
      'ضمان 10 أيام',
    );
    expect(copy.text('missing', 'fallback', isArabic: false), 'fallback');
    expect(copy.freshnessDays, 10);
    expect(revisions, 1);
  });

  test('freshness badge follows editable copy and store settings', () async {
    final fake = _FakeCatalog()
      ..settings = const StoreSettingsEntity(freshnessGuaranteeDays: 3);
    final copy = StoreCopy(fake);
    await copy.load();

    expect(copy.freshnessLabel(true), 'ضمان النضارة 3 أيام');
    expect(copy.freshnessLabel(false), '3-day freshness guarantee');

    fake.blocks = {
      'freshness_guarantee': const StoreContentEntity(
        key: 'freshness_guarantee',
        bodyAr: 'نضارة {days} أيام مضمونة',
        bodyEn: 'Guaranteed {days} days',
      ),
    };
    await copy.load();
    expect(copy.freshnessLabel(true), 'نضارة 3 أيام مضمونة');
    expect(copy.freshnessLabel(false), 'Guaranteed 3 days');
  });
}
