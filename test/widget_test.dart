import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/app/localization/app_strings.dart';
import 'package:love_flowers/app/localization/locale_cubit.dart';
import 'package:love_flowers/app/theme/app_theme.dart';
import 'package:love_flowers/core/constants/app_constants.dart';
import 'package:love_flowers/core/network/storage_urls.dart';
import 'package:love_flowers/core/utils/id_generator.dart';
import 'package:love_flowers/features/auth/domain/entities/app_user.dart';
import 'package:love_flowers/features/auth/presentation/cubit/auth_state.dart';
import 'package:love_flowers/features/cart/domain/entities/cart_item.dart';
import 'package:love_flowers/features/cart/presentation/cubit/cart_state.dart';
import 'package:love_flowers/features/catalog/domain/entities/category.dart';
import 'package:love_flowers/features/catalog/domain/entities/product.dart';
import 'package:love_flowers/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:love_flowers/features/catalog/presentation/cubit/product_listing_cubit.dart';
import 'package:love_flowers/core/error/result.dart';
import 'package:love_flowers/features/orders/domain/entities/address.dart';
import 'package:love_flowers/features/orders/domain/entities/order.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('design system uses the approved botanical palette', () {
    expect(AppColors.forest, const Color(0xFF1F3427));
    expect(AppColors.primaryContainer, const Color(0xFF354B3D));
    expect(AppColors.sage, const Color(0xFF4E6354));
    expect(AppColors.rose, const Color(0xFFFCDBD8));
    expect(AppColors.cream, const Color(0xFFFBF9F4));
    expect(AppColors.surfaceLow, const Color(0xFFF5F3EE));
    expect(AppColors.ink, const Color(0xFF1B1C19));
    // Darkened from the original #737973 so secondary text reaches WCAG AA
    // (4.5:1) on cream, white and surfaceLow backgrounds.
    expect(AppColors.muted, const Color(0xFF6B716B));
    expect(AppColors.sand, const Color(0xFFE4E2DD));
  });

  test('prices are shown as whole grouped Egyptian pounds', () {
    final arabic = AppStrings(
      const LocaleState(Locale('ar'), TextDirection.rtl),
    );
    final english = AppStrings(
      const LocaleState(Locale('en'), TextDirection.ltr),
    );
    expect(arabic.money(1450), '1,450 ج.م');
    expect(arabic.money(259.5), '260 ج.م');
    expect(english.money(1450), 'EGP 1,450');
  });

  test('product entity reads verified Supabase columns', () {
    final product = ProductEntity.fromMap({
      'id': 'p1',
      'category_id': 'c1',
      'name_ar': 'باقة ورد',
      'name_en': 'Rose bouquet',
      'price_egp': 259.50,
      'stock': 7,
      'variant_id': 'v1',
      'image_urls': [
        'https://kdkgkkoscqexgegrukez.supabase.co/storage/v1/object/public/'
            'product-images/roses/1.jpg',
      ],
      'category_name_ar': 'ورود',
      'category_name_en': 'Roses',
      'is_active': true,
      'is_featured': true,
    });

    expect(product.price, 259.5);
    expect(product.effectivePrice, 259.5);
    expect(product.stock, 7);
    expect(product.inStock, isTrue);
    expect(product.variantId, 'v1');
    expect(product.categoryName(false), 'Roses');
    expect(product.coverImage, isNotNull);
    expect(product.hasDiscount, isFalse);
    expect(product.toMap(), isNot(contains('price')));
    expect(product.toMap(), isNot(contains('stock')));
  });

  test('category image path becomes a public storage URL', () {
    final category = CategoryEntity.fromMap({
      'id': 'c1',
      'name_ar': 'ورود',
      'name_en': 'Roses',
      'image_path': 'categories/roses.png',
      'is_active': true,
      'sort_order': 2,
    });
    expect(category.imagePath, 'categories/roses.png');
    expect(
      category.imageUrl,
      '${AppConstants.supabaseUrl}/storage/v1/object/public/'
      'product-images/categories/roses.png',
    );
    expect(category.toMap(), isNot(contains('image_url')));
  });

  test('storage url helper rejects empty paths', () {
    expect(StorageUrls.publicUrl(null), isNull);
    expect(StorageUrls.publicUrl(' '), isNull);
    expect(StorageUrls.publicUrl('a b/صورة.jpg'), contains('a%20b/'));
  });

  test('storage url helper leaves resolved urls untouched', () {
    const absolute =
        '${AppConstants.supabaseUrl}/storage/v1/object/public/'
        'product-images/products/red-roses.png';
    expect(StorageUrls.publicUrl(absolute), absolute);
    expect(
      StorageUrls.publicUrl('https://cdn.example.com/a.jpg'),
      'https://cdn.example.com/a.jpg',
    );
    expect(
      StorageUrls.publicUrl(r'products\white-roses.png'),
      '${AppConstants.supabaseUrl}/storage/v1/object/public/'
      'product-images/products/white-roses.png',
    );
  });

  test('profile role is read only and email comes from auth', () {
    final user = AppUser.fromMap({
      'id': 'u1',
      'full_name': 'سارة',
      'phone': '01000000000',
      'role': 'customer',
    });
    expect(user.role, 'customer');
    expect(user.isAdmin, isFalse);
    expect(user.email, isEmpty);
    expect(user.toMap(), isNot(contains('role')));
    expect(user.toMap(), isNot(contains('email')));
  });

  test('address maps recipient columns and zone id', () {
    final address = AddressEntity.fromMap({
      'id': 'a1',
      'label': 'المنزل',
      'recipient_name': 'سارة',
      'recipient_phone': '01000000000',
      'city': 'القاهرة',
      'district': 'مدينة نصر',
      'street': 'شارع النحرير',
      'building': '12',
      'landmark': 'بجوار المترو',
      'zone_id': 'z1',
      'is_default': true,
    });
    expect(address.fullName, 'سارة');
    expect(address.phone, '01000000000');
    expect(address.notes, 'بجوار المترو');
    expect(address.toMap()['recipient_name'], 'سارة');
    expect(address.toMap(), isNot(contains('full_name')));
  });

  test('order entity reads server-computed EGP totals and status history', () {
    final order = OrderEntity.fromMap({
      'id': 'o1',
      'customer_id': 'u1',
      'status': 'out_for_delivery',
      'subtotal_egp': 420.25,
      'delivery_fee_egp': 30,
      'total_egp': 450.25,
      'payment_method': 'cash_on_delivery',
      'recipient_name': 'سارة',
      'recipient_phone': '01000000000',
      'customer_notes': 'اتصل قبل الوصول',
      'order_items': [
        {
          'id': 'oi1',
          'product_id': 'p1',
          'product_name_ar': 'باقة ورد',
          'product_name_en': 'Rose bouquet',
          'variant_name_ar': 'كبيرة',
          'variant_name_en': 'Large',
          'quantity': 2,
          'unit_price_egp': 210.125,
          'line_total_egp': 420.25,
        },
      ],
      'order_status_history': [
        {
          'id': 'h1',
          'new_status': 'confirmed',
          'created_at': '2026-11-24T10:00:00Z',
        },
        {
          'id': 'h2',
          'new_status': 'out_for_delivery',
          'created_at': '2026-11-24T14:00:00Z',
        },
      ],
    });

    expect(order.status, OrderStatus.outForDelivery);
    expect(order.subtotal, 420.25);
    expect(order.deliveryFee, 30);
    expect(order.total, 450.25);
    expect(order.deliveryInstructions, 'اتصل قبل الوصول');
    expect(order.customerName, 'سارة');
    expect(order.items.single.computedLineTotal, 420.25);
    expect(order.items.single.name(false), 'Rose bouquet - Large');
    expect(order.events.last.status, OrderStatus.outForDelivery);
    expect(order.events.last.note, isEmpty);
  });

  test('compare-at price yields a discount with the current price payable', () {
    final product = ProductEntity.fromMap({
      'id': 'p2',
      'name_ar': 'باقة',
      'name_en': 'Bouquet',
      'price_egp': 300.0,
      'sale_price': 250.0,
      'stock': 3,
    });
    expect(product.hasDiscount, isTrue);
    expect(product.effectivePrice, 250.0);
    expect(product.discountPercent, 17);
  });

  test('cart line totals include flowers, options and add-ons', () {
    final product = ProductEntity.fromMap({
      'id': 'p1',
      'name_en': 'Bouquet',
      'price_egp': 100.0,
      'stock': 5,
    });
    final item = CartItemEntity.fromMap({
      'id': 'ci1',
      'product_id': 'p1',
      'quantity': 2,
      'base_price': 100.0,
      'selections': [
        const CartSelection(
          id: 'o1',
          labelAr: 'تغليف',
          labelEn: 'Wrap',
          amount: 25,
        ),
        const CartSelection(
          id: 'f1',
          labelAr: 'ورد',
          labelEn: 'Roses x3',
          amount: 45,
        ),
        const CartSelection(
          id: 'a1',
          labelAr: 'شريط',
          labelEn: 'Ribbon',
          amount: 10,
        ),
      ],
    }, product: product);
    expect(item.unitPrice, 180.0);
    expect(item.lineTotal, 360.0);
    expect(CartState(items: [item]).subtotal, 360.0);
  });

  test('delivery fee and minimum are read from the active zone', () {
    final zone = DeliveryZoneEntity.fromMap({
      'id': 'z1',
      'name_ar': 'القاهرة',
      'name_en': 'Cairo',
      'delivery_fee_egp': 30,
      'minimum_order_egp': 100,
      'estimated_delivery_minutes': 120,
      'is_active': true,
    });
    expect(zone.fee, 30);
    expect(zone.minimumOrder, 100);
    expect(zone.name(false), 'Cairo');
  });

  test('a session without a profile cannot pass auth guards', () {
    const state = AuthState(
      status: AuthStatus.profileMissing,
      user: AppUser(id: 'u1', email: 'customer@example.com'),
    );
    expect(state.isAuthenticated, isFalse);
    expect(state.hasSession, isTrue);
    expect(state.isAdmin, isFalse);
  });

  test('checkout idempotency keys are unique UUID v4 strings', () {
    final first = IdGenerator.uuidV4();
    final second = IdGenerator.uuidV4();
    final pattern = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    expect(first, matches(pattern));
    expect(second, matches(pattern));
    expect(first, isNot(second));
  });

  test('out-of-order product searches keep the latest results', () async {
    final oldRequest = Completer<Result<List<ProductEntity>>>();
    final newRequest = Completer<Result<List<ProductEntity>>>();
    final repository = _PendingCatalogRepository({
      'old query': oldRequest,
      'new query': newRequest,
    });
    final cubit = ProductListingCubit(repository);

    final oldSearch = cubit.setQuery('old query');
    final newSearch = cubit.setQuery('new query');

    newRequest.complete(
      Ok([
        const ProductEntity(
          id: 'new',
          categoryId: 'category',
          nameAr: 'جديد',
          nameEn: 'New',
        ),
      ]),
    );
    await newSearch;
    oldRequest.complete(
      Ok([
        const ProductEntity(
          id: 'old',
          categoryId: 'category',
          nameAr: 'قديم',
          nameEn: 'Old',
        ),
      ]),
    );
    await oldSearch;

    expect(cubit.state.query, 'new query');
    expect(cubit.state.products.map((product) => product.id), ['new']);
    await cubit.close();
  });
}

class _PendingCatalogRepository implements CatalogRepository {
  _PendingCatalogRepository(this.requests);

  final Map<String, Completer<Result<List<ProductEntity>>>> requests;

  @override
  Future<Result<List<ProductEntity>>> getProducts({
    String? categoryId,
    String? query,
    ProductSort sort = ProductSort.featured,
    int limit = 60,
    int offset = 0,
    bool includeInactive = false,
  }) {
    return requests[query]!.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
