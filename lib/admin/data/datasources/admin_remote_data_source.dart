import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../features/auth/domain/entities/app_user.dart';
import '../../../features/catalog/data/datasources/product_columns.dart';
import '../../../features/catalog/data/datasources/product_row_decorator.dart';
import '../../../features/catalog/domain/entities/category.dart';
import '../../../features/catalog/domain/entities/product.dart';
import '../../../features/catalog/domain/entities/store_location.dart';
import '../../../features/orders/domain/entities/address.dart';
import '../../../features/orders/domain/entities/order.dart';
import '../../domain/entities/cold_storage_log.dart';
import '../../domain/entities/flower_stock.dart';
import '../../domain/entities/flower_type.dart';
import '../../domain/entities/media_item.dart';
import '../../domain/entities/notification_audience.dart';
import '../../domain/entities/notification_template.dart';
import '../../domain/entities/product_addon.dart';
import '../../domain/entities/product_option_group.dart';
import '../../domain/entities/product_variant.dart';
import '../../../features/catalog/domain/entities/store_content.dart';
import '../../../features/catalog/domain/entities/store_settings.dart';

class AdminRemoteDataSource {
  AdminRemoteDataSource(this._client, this._decorator);

  final SupabaseClient? _client;
  final ProductRowDecorator _decorator;

  SupabaseClient get _db {
    final client = _client;
    if (client == null || !AppConstants.isSupabaseConfigured) {
      throw StateError('Supabase is not configured');
    }
    return client;
  }

  Future<void> _ensureAdmin() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) throw StateError('Not signed in');
    final row = await _db
        .from('profiles')
        .select('role')
        .eq('id', uid)
        .maybeSingle();
    if (row?['role'] != 'admin') throw StateError('Admin only');
  }

  Future<List<ProductEntity>> getProducts() async {
    await _ensureAdmin();
    final rows = await _db
        .from('products')
        .select(productPublicColumns)
        .order('created_at', ascending: false);
    final products = await _decorator.decorate(
      rows.map((row) => Map<String, dynamic>.from(row)).toList(),
    );
    final costs = await _productCosts(
      products.map((product) => product.id).toList(),
    );
    if (costs.isEmpty) return products;
    return [
      for (final product in products)
        product.copyWith(costEgp: costs[product.id] ?? product.costEgp),
    ];
  }

  /// Internal unit costs live behind an admin-only view so the storefront
  /// column can stay unreadable for customers. Until the migration that
  /// creates the view is applied, fall back to the column itself.
  Future<Map<String, double?>> _productCosts(List<String> productIds) async {
    if (productIds.isEmpty) return const <String, double?>{};
    try {
      final rows = await _db
          .from('admin_product_costs')
          .select('product_id, cost_egp')
          .inFilter('product_id', productIds);
      return _costsFromRows(rows, 'product_id');
    } catch (_) {
      try {
        final rows = await _db
            .from('products')
            .select('id, cost_egp')
            .inFilter('id', productIds);
        return _costsFromRows(rows, 'id');
      } catch (_) {
        return const <String, double?>{};
      }
    }
  }

  Map<String, double?> _costsFromRows(List<dynamic> rows, String idColumn) {
    return <String, double?>{
      for (final raw in rows)
        if (raw is Map && raw[idColumn] is String)
          raw[idColumn] as String: (raw['cost_egp'] as num?)?.toDouble(),
    };
  }

  Future<ProductEntity> saveProduct(ProductEntity product) async {
    await _ensureAdmin();
    final payload = product.toMap()..remove('id');
    if ((payload['category_id'] as String?)?.isEmpty ?? true) {
      payload.remove('category_id');
    }
    final Map<String, dynamic> row;
    if (product.id.isEmpty) {
      row = Map<String, dynamic>.from(
        await _db
            .from('products')
            .insert(payload)
            .select(productPublicColumns)
            .single(),
      );
    } else {
      row = Map<String, dynamic>.from(
        await _db
            .from('products')
            .update(payload)
            .eq('id', product.id)
            .select(productPublicColumns)
            .single(),
      );
    }

    final productId = row['id'] as String;
    // Admin form writes EGP directly: salePrice is the current price and
    // `price` is the optional compare-at (old) price.
    final currentPrice = product.salePrice > 0
        ? product.salePrice
        : product.price;
    final compareAt = product.salePrice > 0 && product.price > product.salePrice
        ? product.price
        : 0.0;

    if (currentPrice > 0) {
      var variant = await _db
          .from('product_variants')
          .select('id')
          .eq('product_id', productId)
          .eq('is_default', true)
          .order('created_at')
          .limit(1)
          .maybeSingle();
      variant ??= Map<String, dynamic>.from(
        await _db
            .from('product_variants')
            .insert(<String, dynamic>{
              'product_id': productId,
              'name_ar': product.nameAr,
              'name_en': product.nameEn,
              'sku': 'LF-$productId',
              'price_egp': currentPrice,
              'is_default': true,
              'is_active': true,
            })
            .select('id')
            .single(),
      );
      final variantId = variant['id'] as String;
      await _db
          .from('product_variants')
          .update(<String, dynamic>{
            'price_egp': currentPrice,
            'compare_at_price_egp': compareAt > 0 ? compareAt : null,
          })
          .eq('id', variantId);

      // Stock lives per branch, not on products.
      final branch = await _db
          .from('branches')
          .select('id')
          .eq('is_active', true)
          .eq('is_default', true)
          .limit(1)
          .maybeSingle();
      final branchId = branch?['id'] as String?;
      if (branchId != null && product.stock >= 0) {
        final stockRow = await _db
            .from('inventory')
            .select('id')
            .eq('branch_id', branchId)
            .eq('variant_id', variantId)
            .maybeSingle();
        if (stockRow == null) {
          await _db.from('inventory').insert(<String, dynamic>{
            'branch_id': branchId,
            'variant_id': variantId,
            'quantity': product.stock,
            'reserved_quantity': 0,
          });
        } else {
          await _db
              .from('inventory')
              .update(<String, dynamic>{'quantity': product.stock})
              .eq('id', stockRow['id'] as String);
        }
      }
    }

    // Storage holds relative paths in product-images, never external URLs.
    final imagePath = product.imageUrls.isEmpty
        ? null
        : product.imageUrls.first.trim();
    if (imagePath != null &&
        imagePath.isNotEmpty &&
        !imagePath.toLowerCase().startsWith('http')) {
      final existingImage = await _db
          .from('product_images')
          .select('id')
          .eq('product_id', productId)
          .eq('is_primary', true)
          .limit(1)
          .maybeSingle();
      if (existingImage == null) {
        await _db.from('product_images').insert(<String, dynamic>{
          'product_id': productId,
          'storage_path': imagePath,
          'is_primary': true,
          'sort_order': 0,
        });
      } else {
        await _db
            .from('product_images')
            .update(<String, dynamic>{'storage_path': imagePath})
            .eq('id', existingImage['id'] as String);
      }
    }

    final decorated = await _decorator.decorate([row]);
    if (decorated.isEmpty) throw StateError('Could not reload product');
    // The cost column is not part of the public select, so restore the value
    // that was just written instead of showing an empty margin.
    return decorated.first.copyWith(costEgp: product.costEgp);
  }

  Future<void> deleteProduct(String id) async {
    await _ensureAdmin();
    await _db
        .from('products')
        .update(<String, dynamic>{'is_active': false})
        .eq('id', id);
  }

  Future<List<CategoryEntity>> getCategories() async {
    await _ensureAdmin();
    final rows = await _db.from('categories').select('*').order('sort_order');
    return rows
        .map((row) => CategoryEntity.fromMap(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<CategoryEntity> saveCategory(CategoryEntity category) async {
    await _ensureAdmin();
    final payload = category.toMap()..remove('id');
    final Map<String, dynamic> row;
    if (category.id.isEmpty) {
      row = Map<String, dynamic>.from(
        await _db.from('categories').insert(payload).select('*').single(),
      );
    } else {
      row = Map<String, dynamic>.from(
        await _db
            .from('categories')
            .update(payload)
            .eq('id', category.id)
            .select('*')
            .single(),
      );
    }
    return CategoryEntity.fromMap(row);
  }

  Future<void> deleteCategory(String id) async {
    await _ensureAdmin();
    await _db
        .from('categories')
        .update(<String, dynamic>{'is_active': false})
        .eq('id', id);
  }

  Future<List<OrderEntity>> getOrders() async {
    await _ensureAdmin();
    final rows = await _db
        .from('orders')
        .select(
          '*, order_items(*, order_item_options(*), order_item_flowers(*), '
          'order_item_addons(*)), order_status_history(*)',
        )
        .order('created_at', ascending: false);
    return rows
        .map((row) => OrderEntity.fromMap(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<void> setOrderFulfillment({
    required String orderId,
    required String fulfillmentType,
    required double deliveryFee,
    String? pickupBranchId,
  }) async {
    await _ensureAdmin();
    await _db.rpc<dynamic>(
      'admin_set_order_fulfillment',
      params: <String, dynamic>{
        'p_order_id': orderId,
        'p_fulfillment_type': fulfillmentType,
        'p_delivery_fee': deliveryFee,
        'p_pickup_branch_id': pickupBranchId,
      },
    );
  }

  Future<OrderEntity> setOrderStatus(String orderId, OrderStatus status) async {
    await _ensureAdmin();
    await _db.rpc<dynamic>(
      'admin_update_order_status',
      params: <String, dynamic>{
        'p_order_id': orderId,
        'p_new_status': status.value,
        'p_note': '',
      },
    );
    final row = await _db
        .from('orders')
        .select(
          '*, order_items(*, order_item_options(*), order_item_flowers(*), '
          'order_item_addons(*)), order_status_history(*)',
        )
        .eq('id', orderId)
        .single();
    return OrderEntity.fromMap(Map<String, dynamic>.from(row));
  }

  Future<List<AppUser>> getCustomers() async {
    await _ensureAdmin();
    final rows = await _db
        .from('profiles')
        .select('id, full_name, phone, avatar_url, role, created_at')
        .order('created_at', ascending: false);
    return rows
        .map((row) => AppUser.fromMap(Map<String, dynamic>.from(row)))
        .toList();
  }

  /// The branch the dashboard edits as "the shop". Same selection rule as the
  /// customer app, so both always point at one row.
  Future<StoreLocation?> getStoreLocation() async {
    await _ensureAdmin();
    final rows = await _db
        .from('branches')
        .select(StoreLocation.columns)
        .eq('is_active', true)
        .order('created_at');
    return StoreLocation.fromBranches(
      rows.map((row) => Map<String, dynamic>.from(row)).toList(),
    );
  }

  /// Updates the existing branch row. It never inserts: creating a second
  /// branch would split inventory and delivery zones.
  Future<StoreLocation> saveStoreLocation(StoreLocation location) async {
    await _ensureAdmin();
    if (location.id.isEmpty) {
      throw StateError('No branch selected');
    }
    final payload = <String, dynamic>{
      'address': _nullIfEmpty(location.address),
      'address_en': _nullIfEmpty(location.addressEn),
      'phone': _nullIfEmpty(location.phone),
      'map_url': _nullIfEmpty(location.mapUrl),
      'opening_hours_ar': _nullIfEmpty(location.openingHoursAr),
      'opening_hours_en': _nullIfEmpty(location.openingHoursEn),
      'latitude': location.latitude,
      'longitude': location.longitude,
    };
    final row = await _db
        .from('branches')
        .update(payload)
        .eq('id', location.id)
        .select(StoreLocation.columns)
        .single();
    return StoreLocation.fromMap(Map<String, dynamic>.from(row));
  }

  String? _nullIfEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<List<DeliveryZoneEntity>> getZones() async {
    await _ensureAdmin();
    final rows = await _db
        .from('delivery_zones')
        .select('*')
        .order('sort_order');
    return rows
        .map(
          (row) => DeliveryZoneEntity.fromMap(Map<String, dynamic>.from(row)),
        )
        .toList();
  }

  Future<DeliveryZoneEntity> saveZone(DeliveryZoneEntity zone) async {
    await _ensureAdmin();
    final branchId = zone.branchId.isNotEmpty
        ? zone.branchId
        : (await _db
                  .from('branches')
                  .select('id')
                  .eq('is_active', true)
                  .eq('is_default', true)
                  .limit(1)
                  .maybeSingle())?['id']
              as String?;
    if (branchId == null) {
      throw StateError('No active default branch exists');
    }
    final payload = <String, dynamic>{
      'branch_id': branchId,
      'name_ar': zone.nameAr.trim(),
      'name_en': zone.nameEn.trim(),
      'delivery_fee_egp': zone.fee < 0 ? 0 : zone.fee,
      'minimum_order_egp': zone.minimumOrder < 0 ? 0 : zone.minimumOrder,
      'estimated_delivery_minutes': zone.estimatedMinutes > 0
          ? zone.estimatedMinutes
          : null,
      'is_active': zone.isActive,
      'sort_order': zone.sortOrder,
    };
    final Map<String, dynamic> row;
    if (zone.id.isEmpty) {
      row = Map<String, dynamic>.from(
        await _db.from('delivery_zones').insert(payload).select('*').single(),
      );
    } else {
      row = Map<String, dynamic>.from(
        await _db
            .from('delivery_zones')
            .update(payload)
            .eq('id', zone.id)
            .select('*')
            .single(),
      );
    }
    return DeliveryZoneEntity.fromMap(row);
  }

  Future<void> deleteZone(String id) async {
    await _ensureAdmin();
    await _db
        .from('delivery_zones')
        .update(<String, dynamic>{'is_active': false})
        .eq('id', id);
  }

  /// Live stem availability for the store's default branch.
  Future<List<FlowerStockEntity>> getFlowerStock() async {
    await _ensureAdmin();
    final branch = await _db
        .from('branches')
        .select('id')
        .eq('is_active', true)
        .eq('is_default', true)
        .limit(1)
        .maybeSingle();
    final branchId = branch?['id'] as String?;
    if (branchId == null) return const <FlowerStockEntity>[];
    final rows = await _db
        .from('branch_flower_inventory')
        .select('*, flower_types(name_ar, name_en)')
        .eq('branch_id', branchId)
        .order('quantity');
    return rows
        .map((row) => FlowerStockEntity.fromMap(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<FlowerStockEntity> updateFlowerStockQuantity(
    String id,
    int quantity,
  ) async {
    await _ensureAdmin();
    if (quantity < 0) {
      throw ArgumentError.value(quantity, 'quantity', 'Must not be negative');
    }

    final branch = await _db
        .from('branches')
        .select('id')
        .eq('is_active', true)
        .eq('is_default', true)
        .limit(1)
        .maybeSingle();
    final branchId = branch?['id'] as String?;
    if (branchId == null) {
      throw StateError('No active default branch');
    }

    final row = await _db
        .from('branch_flower_inventory')
        .update(<String, dynamic>{'quantity': quantity})
        .eq('id', id)
        .eq('branch_id', branchId)
        .lte('reserved_quantity', quantity)
        .select('*, flower_types(name_ar, name_en)')
        .maybeSingle();
    if (row == null) {
      throw StateError('Quantity cannot be lower than reserved stock');
    }
    return FlowerStockEntity.fromMap(Map<String, dynamic>.from(row));
  }

  Future<List<ColdStorageLogEntity>> getColdStorageLogs() async {
    await _ensureAdmin();
    final rows = await _db
        .from('cold_storage_logs')
        .select('*')
        .order('created_at', ascending: false)
        .limit(20);
    return rows
        .map(
          (row) => ColdStorageLogEntity.fromMap(Map<String, dynamic>.from(row)),
        )
        .toList();
  }

  Future<ColdStorageLogEntity> addColdStorageLog({
    required double temperatureC,
    int? humidityPercent,
    String note = '',
  }) async {
    await _ensureAdmin();
    final row = await _db
        .from('cold_storage_logs')
        .insert(<String, dynamic>{
          'temperature_c': temperatureC,
          'humidity_percent': ?humidityPercent,
          'note': note.trim(),
        })
        .select('*')
        .single();
    return ColdStorageLogEntity.fromMap(Map<String, dynamic>.from(row));
  }

  Future<List<FlowerTypeEntity>> getFlowerTypes() async {
    await _ensureAdmin();
    final rows = await _db.from('flower_types').select('*').order('sort_order');
    return rows
        .map((row) => _flowerTypeFromMap(Map<String, dynamic>.from(row)))
        .toList();
  }

  FlowerTypeEntity _flowerTypeFromMap(Map<String, dynamic> map) {
    return FlowerTypeEntity(
      id: map['id'] as String? ?? '',
      nameAr: map['name_ar'] as String? ?? '',
      nameEn: map['name_en'] as String? ?? '',
      slug: map['slug'] as String? ?? '',
      basePrice: (map['base_price_egp'] as num?)?.toDouble() ?? 0,
      imagePath: map['image_path'] as String? ?? '',
      isActive: map['is_active'] as bool? ?? true,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }

  Future<FlowerTypeEntity> saveFlowerType(FlowerTypeEntity flower) async {
    await _ensureAdmin();
    final payload = <String, dynamic>{
      'name_ar': flower.nameAr.trim(),
      'name_en': flower.nameEn.trim(),
      'base_price_egp': flower.basePrice,
      'image_path': flower.imagePath.trim(),
      'is_active': flower.isActive,
      'sort_order': flower.sortOrder,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    final row = flower.id.isEmpty
        ? await _db
              .from('flower_types')
              .insert({...payload, 'slug': _slugFor(flower.nameEn)})
              .select('*')
              .single()
        : await _db
              .from('flower_types')
              .update(payload)
              .eq('id', flower.id)
              .select('*')
              .single();
    return _flowerTypeFromMap(Map<String, dynamic>.from(row));
  }

  String _slugFor(String value) {
    final slug = value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty
        ? 'flower-${DateTime.now().millisecondsSinceEpoch}'
        : slug;
  }

  Future<void> deleteFlowerType(String id) async {
    await _ensureAdmin();
    await _db.from('flower_types').delete().eq('id', id);
  }

  Future<List<StoreContentEntity>> getContentBlocks() async {
    await _ensureAdmin();
    final rows = await _db
        .from('content_blocks')
        .select('*')
        .order('sort_order');
    return rows
        .map(
          (row) => StoreContentEntity.fromMap(Map<String, dynamic>.from(row)),
        )
        .toList();
  }

  /// Sends one message to the selected audience through the server-side RPC;
  /// the trigger fans out one push per inserted notification row.
  Future<int> sendBroadcastNotification({
    required String titleAr,
    required String titleEn,
    required String bodyAr,
    required String bodyEn,
    required NotificationAudience audience,
    List<String> userIds = const [],
  }) async {
    await _ensureAdmin();
    final response = await _db.rpc(
      'admin_send_notification',
      params: {
        'p_title_ar': titleAr.trim(),
        'p_title_en': titleEn.trim(),
        'p_body_ar': bodyAr.trim(),
        'p_body_en': bodyEn.trim(),
        'p_audience': audience.wireValue,
        'p_user_ids': audience == NotificationAudience.selected
            ? userIds
            : null,
      },
    );
    return (response as num?)?.toInt() ?? 0;
  }

  Future<void> saveContentBlock(StoreContentEntity block) async {
    await _ensureAdmin();
    await _db.from('content_blocks').upsert({
      'key': block.key,
      'image_path': block.imagePath.trim().isEmpty
          ? null
          : block.imagePath.trim(),
      'title_ar': block.titleAr.trim(),
      'title_en': block.titleEn.trim(),
      'body_ar': block.bodyAr.trim(),
      'body_en': block.bodyEn.trim(),
      'cta_label_ar': block.ctaLabelAr.trim(),
      'cta_label_en': block.ctaLabelEn.trim(),
      'cta_route': block.ctaRoute.trim(),
      'is_active': block.isActive,
      'sort_order': block.sortOrder,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> deleteContentBlock(String key) async {
    await _ensureAdmin();
    await _db.from('content_blocks').delete().eq('key', key);
  }

  Future<List<NotificationTemplateEntity>> getNotificationTemplates() async {
    await _ensureAdmin();
    final rows = await _db
        .from('notification_templates')
        .select('*')
        .order('status');
    return rows
        .map(
          (row) => NotificationTemplateEntity.fromMap(
            Map<String, dynamic>.from(row),
          ),
        )
        .toList();
  }

  Future<void> saveNotificationTemplate(
    NotificationTemplateEntity template,
  ) async {
    await _ensureAdmin();
    await _db.from('notification_templates').upsert({
      'status': template.status,
      'title_ar': template.titleAr.trim(),
      'title_en': template.titleEn.trim(),
      'body_ar': template.bodyAr.trim(),
      'body_en': template.bodyEn.trim(),
      'is_active': template.isActive,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<List<ProductVariantEntity>> getProductVariants(
    String productId,
  ) async {
    await _ensureAdmin();
    final rows = await _db
        .from('product_variants')
        .select('*')
        .eq('product_id', productId)
        .order('created_at');
    return rows
        .map(
          (row) => ProductVariantEntity.fromMap(Map<String, dynamic>.from(row)),
        )
        .toList();
  }

  Future<void> saveProductVariant(ProductVariantEntity variant) async {
    await _ensureAdmin();
    if (variant.isDefault) {
      await _db
          .from('product_variants')
          .update({'is_default': false})
          .eq('product_id', variant.productId);
    }
    final payload = <String, dynamic>{
      'product_id': variant.productId,
      'name_ar': variant.nameAr.trim(),
      'name_en': variant.nameEn.trim(),
      'price_egp': variant.price,
      'compare_at_price_egp': variant.compareAtPrice,
      'sku': variant.sku.trim().isEmpty ? null : variant.sku.trim(),
      'is_default': variant.isDefault,
      'is_active': variant.isActive,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (variant.id.isEmpty) {
      await _db.from('product_variants').insert(payload);
    } else {
      await _db.from('product_variants').update(payload).eq('id', variant.id);
    }
  }

  Future<void> deleteProductVariant(String id) async {
    await _ensureAdmin();
    await _db.from('product_variants').delete().eq('id', id);
  }

  Future<List<ProductOptionGroupEntity>> getProductOptionGroups(
    String productId,
  ) async {
    await _ensureAdmin();
    final rows = await _db
        .from('product_option_groups')
        .select('*, product_options(*)')
        .eq('product_id', productId)
        .order('sort_order');
    return rows
        .map(
          (row) =>
              ProductOptionGroupEntity.fromMap(Map<String, dynamic>.from(row)),
        )
        .toList();
  }

  Future<void> saveProductOptionGroup(ProductOptionGroupEntity group) async {
    await _ensureAdmin();
    final payload = <String, dynamic>{
      'product_id': group.productId,
      'name_ar': group.nameAr.trim(),
      'name_en': group.nameEn.trim(),
      'selection_type': group.selectionType,
      'is_required': group.isRequired,
      'min_selections': group.minSelections,
      'max_selections': group.maxSelections,
      'sort_order': group.sortOrder,
      'is_active': group.isActive,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (group.id.isEmpty) {
      await _db.from('product_option_groups').insert(payload);
    } else {
      await _db
          .from('product_option_groups')
          .update(payload)
          .eq('id', group.id);
    }
  }

  Future<void> deleteProductOptionGroup(String id) async {
    await _ensureAdmin();
    await _db.from('product_options').delete().eq('group_id', id);
    await _db.from('product_option_groups').delete().eq('id', id);
  }

  Future<void> saveProductOptionValue(ProductOptionValueEntity value) async {
    await _ensureAdmin();
    final payload = <String, dynamic>{
      'group_id': value.groupId,
      'name_ar': value.nameAr.trim(),
      'name_en': value.nameEn.trim(),
      'price_delta_egp': value.priceDelta,
      'sort_order': value.sortOrder,
      'is_active': value.isActive,
    };
    if (value.id.isEmpty) {
      await _db.from('product_options').insert(payload);
    } else {
      await _db.from('product_options').update(payload).eq('id', value.id);
    }
  }

  Future<void> deleteProductOptionValue(String id) async {
    await _ensureAdmin();
    await _db.from('product_options').delete().eq('id', id);
  }

  Future<List<ProductAddonEntity>> getProductAddons(String productId) async {
    await _ensureAdmin();
    final rows = await _db
        .from('product_addons')
        .select(
          '*, product_variants!inner(name_ar, name_en, products(name_ar, name_en))',
        )
        .eq('product_id', productId)
        .order('sort_order');
    return rows.map((raw) {
      final row = Map<String, dynamic>.from(raw);
      final variant = row['product_variants'] is Map
          ? Map<String, dynamic>.from(row['product_variants'] as Map)
          : const <String, dynamic>{};
      final product = variant['products'] is Map
          ? Map<String, dynamic>.from(variant['products'] as Map)
          : const <String, dynamic>{};
      final baseAr = variant['name_ar'] as String? ?? '';
      final baseEn = variant['name_en'] as String? ?? '';
      final productAr = product['name_ar'] as String? ?? '';
      final productEn = product['name_en'] as String? ?? '';
      return ProductAddonEntity(
        id: row['id'] as String? ?? '',
        productId: row['product_id'] as String? ?? '',
        addonVariantId: row['addon_variant_id'] as String? ?? '',
        nameAr: productAr.isEmpty ? baseAr : '$productAr · $baseAr',
        nameEn: productEn.isEmpty ? baseEn : '$productEn · $baseEn',
        priceOverride: (row['price_override_egp'] as num?)?.toDouble(),
        maxQuantity: (row['max_quantity'] as num?)?.toInt() ?? 1,
        sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
        isActive: row['is_active'] as bool? ?? true,
      );
    }).toList();
  }

  Future<List<AddonVariantOption>> getAddonVariants() async {
    await _ensureAdmin();
    final rows = await _db
        .from('product_variants')
        .select('id, name_ar, name_en, products(name_ar, name_en)')
        .eq('is_active', true)
        .order('name_en');
    return rows.map((raw) {
      final row = Map<String, dynamic>.from(raw);
      final product = row['products'] is Map
          ? Map<String, dynamic>.from(row['products'] as Map)
          : const <String, dynamic>{};
      final baseAr = row['name_ar'] as String? ?? '';
      final baseEn = row['name_en'] as String? ?? '';
      final productAr = product['name_ar'] as String? ?? '';
      final productEn = product['name_en'] as String? ?? '';
      return AddonVariantOption(
        id: row['id'] as String? ?? '',
        nameAr: productAr.isEmpty ? baseAr : '$productAr · $baseAr',
        nameEn: productEn.isEmpty ? baseEn : '$productEn · $baseEn',
      );
    }).toList();
  }

  Future<void> saveProductAddon(ProductAddonEntity addon) async {
    await _ensureAdmin();
    final payload = <String, dynamic>{
      'product_id': addon.productId,
      'addon_variant_id': addon.addonVariantId,
      'price_override_egp': addon.priceOverride,
      'max_quantity': addon.maxQuantity,
      'sort_order': addon.sortOrder,
      'is_active': addon.isActive,
    };
    if (addon.id.isEmpty) {
      await _db.from('product_addons').insert(payload);
    } else {
      await _db.from('product_addons').update(payload).eq('id', addon.id);
    }
  }

  Future<void> deleteProductAddon(String id) async {
    await _ensureAdmin();
    await _db.from('product_addons').delete().eq('id', id);
  }

  Future<StoreSettingsEntity> getStoreSettings() async {
    await _ensureAdmin();
    final row = await _db
        .from('store_settings')
        .select('*')
        .eq('id', 1)
        .maybeSingle();
    return StoreSettingsEntity.fromMap(
      row == null ? const <String, dynamic>{} : Map<String, dynamic>.from(row),
    );
  }

  Future<void> saveStoreSettings(StoreSettingsEntity settings) async {
    await _ensureAdmin();
    await _db.from('store_settings').upsert({
      'id': 1,
      'delivery_slots': settings.deliverySlots,
      'cod_note_ar': settings.codNoteAr.trim(),
      'cod_note_en': settings.codNoteEn.trim(),
      'freshness_guarantee_days': settings.freshnessGuaranteeDays,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<String> uploadImage({
    required Uint8List bytes,
    required String fileName,
    required String folder,
  }) async {
    await _ensureAdmin();
    final extension = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : 'jpg';
    final safeExtension = ['jpg', 'jpeg', 'png', 'webp'].contains(extension)
        ? extension
        : 'jpg';
    final path =
        '$folder/${DateTime.now().microsecondsSinceEpoch}.$safeExtension';
    final contentType = switch (safeExtension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    await _db.storage
        .from(AppConstants.productImagesBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );
    return path;
  }

  Future<List<MediaItem>> getMediaItems() async {
    await _ensureAdmin();
    final productRows = await _db
        .from('product_images')
        .select(
          'id, product_id, storage_path, is_primary, sort_order, '
          'alt_text_ar, alt_text_en, products(name_ar, name_en)',
        )
        .order('sort_order');
    final categoryRows = await _db
        .from('categories')
        .select('id, name_ar, name_en, image_path');
    final flowerRows = await _db
        .from('flower_types')
        .select('id, name_ar, name_en, image_path');

    final items = <MediaItem>[];
    for (final raw in productRows) {
      final row = Map<String, dynamic>.from(raw);
      final product = row['products'] is Map
          ? Map<String, dynamic>.from(row['products'] as Map)
          : const <String, dynamic>{};
      final path = (row['storage_path'] as String? ?? '').trim();
      if (path.isEmpty) continue;
      items.add(
        MediaItem(
          id: row['id'] as String,
          ownerId: row['product_id'] as String,
          type: MediaOwnerType.product,
          ownerNameAr: product['name_ar'] as String? ?? '',
          ownerNameEn: product['name_en'] as String? ?? '',
          storagePath: path,
          isPrimary: row['is_primary'] as bool? ?? false,
          sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
          altTextAr: row['alt_text_ar'] as String? ?? '',
          altTextEn: row['alt_text_en'] as String? ?? '',
        ),
      );
    }
    for (final raw in categoryRows) {
      final row = Map<String, dynamic>.from(raw);
      final path = (row['image_path'] as String? ?? '').trim();
      if (path.isEmpty) continue;
      items.add(
        MediaItem(
          id: row['id'] as String,
          ownerId: row['id'] as String,
          type: MediaOwnerType.category,
          ownerNameAr: row['name_ar'] as String? ?? '',
          ownerNameEn: row['name_en'] as String? ?? '',
          storagePath: path,
        ),
      );
    }
    for (final raw in flowerRows) {
      final row = Map<String, dynamic>.from(raw);
      final path = (row['image_path'] as String? ?? '').trim();
      if (path.isEmpty) continue;
      items.add(
        MediaItem(
          id: row['id'] as String,
          ownerId: row['id'] as String,
          type: MediaOwnerType.flowerType,
          ownerNameAr: row['name_ar'] as String? ?? '',
          ownerNameEn: row['name_en'] as String? ?? '',
          storagePath: path,
        ),
      );
    }

    items.sort((a, b) {
      final byType = a.type.index.compareTo(b.type.index);
      if (byType != 0) return byType;
      return a.ownerNameEn.compareTo(b.ownerNameEn);
    });
    return items;
  }

  Future<List<MediaOwnerOption>> getFlowerTypeOwners() async {
    await _ensureAdmin();
    final rows = await _db
        .from('flower_types')
        .select('id, name_ar, name_en')
        .order('name_ar');
    return rows
        .map(
          (row) => MediaOwnerOption(
            id: row['id'] as String,
            nameAr: row['name_ar'] as String? ?? '',
            nameEn: row['name_en'] as String? ?? '',
          ),
        )
        .toList();
  }

  Future<String> addMedia({
    required MediaOwnerType type,
    required String ownerId,
    required String storagePath,
    bool isPrimary = false,
  }) async {
    await _ensureAdmin();
    switch (type) {
      case MediaOwnerType.product:
        if (isPrimary) {
          await _db
              .from('product_images')
              .update({'is_primary': false})
              .eq('product_id', ownerId);
        }
        final maxSort = await _db
            .from('product_images')
            .select('sort_order')
            .eq('product_id', ownerId)
            .order('sort_order', ascending: false)
            .limit(1)
            .maybeSingle();
        final sortOrder = ((maxSort?['sort_order'] as num?)?.toInt() ?? -1) + 1;
        await _db.from('product_images').insert({
          'product_id': ownerId,
          'storage_path': storagePath,
          'is_primary': isPrimary,
          'sort_order': sortOrder,
          'alt_text_ar': null,
          'alt_text_en': null,
        });
        return storagePath;
      case MediaOwnerType.category:
        return _setSingleImage(
          table: 'categories',
          ownerId: ownerId,
          storagePath: storagePath,
        );
      case MediaOwnerType.flowerType:
        return _setSingleImage(
          table: 'flower_types',
          ownerId: ownerId,
          storagePath: storagePath,
        );
    }
  }

  Future<String> _setSingleImage({
    required String table,
    required String ownerId,
    required String storagePath,
  }) async {
    final existing = await _db
        .from(table)
        .select('image_path')
        .eq('id', ownerId)
        .maybeSingle();
    final oldPath = (existing?['image_path'] as String? ?? '').trim();
    final updated = await _db
        .from(table)
        .update({'image_path': storagePath})
        .eq('id', ownerId)
        .select('id');
    if (updated.isEmpty) {
      throw StateError('Image owner not found');
    }
    if (oldPath.isNotEmpty && oldPath != storagePath) {
      await _deleteStorageIfUnused(oldPath);
    }
    return storagePath;
  }

  Future<void> replaceMedia({
    required MediaItem item,
    required String storagePath,
  }) async {
    await _ensureAdmin();
    switch (item.type) {
      case MediaOwnerType.product:
        final updated = await _db
            .from('product_images')
            .update({'storage_path': storagePath})
            .eq('id', item.id)
            .select('id');
        if (updated.isEmpty) throw StateError('Image not found');
      case MediaOwnerType.category:
        final updated = await _db
            .from('categories')
            .update({'image_path': storagePath})
            .eq('id', item.ownerId)
            .select('id');
        if (updated.isEmpty) throw StateError('Image owner not found');
      case MediaOwnerType.flowerType:
        final updated = await _db
            .from('flower_types')
            .update({'image_path': storagePath})
            .eq('id', item.ownerId)
            .select('id');
        if (updated.isEmpty) throw StateError('Image owner not found');
    }
    if (item.storagePath != storagePath) {
      await _deleteStorageIfUnused(item.storagePath);
    }
  }

  /// Edits product-image metadata. Primary is set through a server-side
  /// function so concurrent editors cannot leave two images primary.
  Future<void> updateProductImage({
    required String id,
    String? altTextAr,
    String? altTextEn,
    int? sortOrder,
    bool makePrimary = false,
  }) async {
    await _ensureAdmin();
    if (makePrimary) {
      await _db.rpc(
        'admin_set_primary_product_image',
        params: {'p_image_id': id},
      );
    }
    final payload = <String, dynamic>{
      if (altTextAr != null)
        'alt_text_ar': altTextAr.trim().isEmpty ? null : altTextAr.trim(),
      if (altTextEn != null)
        'alt_text_en': altTextEn.trim().isEmpty ? null : altTextEn.trim(),
      'sort_order': ?sortOrder,
    };
    if (payload.isEmpty) return;
    final updated = await _db
        .from('product_images')
        .update(payload)
        .eq('id', id)
        .select('id');
    if (updated.isEmpty) throw StateError('Image not found');
  }

  Future<void> deleteMedia(MediaItem item) async {
    await _ensureAdmin();
    switch (item.type) {
      case MediaOwnerType.product:
        await _db.from('product_images').delete().eq('id', item.id);
        if (item.isPrimary) {
          final next = await _db
              .from('product_images')
              .select('id')
              .eq('product_id', item.ownerId)
              .order('sort_order')
              .limit(1)
              .maybeSingle();
          if (next != null) {
            await _db
                .from('product_images')
                .update({'is_primary': true})
                .eq('id', next['id'] as String);
          }
        }
      case MediaOwnerType.category:
        await _db
            .from('categories')
            .update({'image_path': ''})
            .eq('id', item.ownerId);
      case MediaOwnerType.flowerType:
        await _db
            .from('flower_types')
            .update({'image_path': ''})
            .eq('id', item.ownerId);
    }
    await _deleteStorageIfUnused(item.storagePath);
  }

  Future<void> _deleteStorageIfUnused(String path) async {
    final normalized = path.trim();
    if (normalized.isEmpty) return;
    final checks = await Future.wait([
      _db
          .from('product_images')
          .select('id')
          .eq('storage_path', normalized)
          .limit(1),
      _db.from('categories').select('id').eq('image_path', normalized).limit(1),
      _db
          .from('flower_types')
          .select('id')
          .eq('image_path', normalized)
          .limit(1),
    ]);
    if (checks.any((rows) => rows.isNotEmpty)) return;
    try {
      await _db.storage.from(AppConstants.productImagesBucket).remove([
        normalized,
      ]);
    } catch (error) {
      developer.log('Storage cleanup failed for $normalized: $error');
    }
  }

  Future<String> createManualOrder({
    required String customerId,
    required Map<String, dynamic> address,
    required List<Map<String, dynamic>> items,
    required String checkoutKey,
    required String deliveryDate,
    required String deliveryTimeSlot,
    String? customerNotes,
  }) async {
    await _ensureAdmin();
    final result = await _db.rpc(
      'admin_create_order',
      params: <String, dynamic>{
        'p_customer_id': customerId,
        'p_address': address,
        'p_items': items,
        'p_checkout_key': checkoutKey,
        'p_delivery_date': deliveryDate,
        'p_delivery_time_slot': deliveryTimeSlot,
        'p_customer_notes': customerNotes,
      },
    );
    final map = result is Map ? Map<String, dynamic>.from(result) : null;
    return map?['order_number'] as String? ?? '';
  }

  Future<Map<String, num>> getDashboardStats() async {
    await _ensureAdmin();
    final branch = await _db
        .from('branches')
        .select('id')
        .eq('is_active', true)
        .eq('is_default', true)
        .limit(1)
        .maybeSingle();
    final branchId = branch?['id'] as String?;

    final results = await Future.wait([
      _db.from('orders').select('total_egp, status'),
      _db.from('products').select('id'),
      _db.from('profiles').select('id, role'),
      branchId == null
          ? Future<List<dynamic>>.value(const <dynamic>[])
          : _db
                .from('inventory')
                .select('quantity, reserved_quantity')
                .eq('branch_id', branchId),
    ]);

    final orders = results[0];
    final products = results[1];
    final profiles = results[2];
    final inventory = results[3];

    num revenue = 0;
    for (final row in orders) {
      if (row['status'] != 'cancelled') {
        revenue += (row['total_egp'] as num?) ?? 0;
      }
    }
    // Stock is per branch; counting every branch would overstate low stock.
    final lowStock = inventory.where((row) {
      final available =
          ((row['quantity'] as num?) ?? 0) -
          ((row['reserved_quantity'] as num?) ?? 0);
      return available <= 5;
    }).length;

    return <String, num>{
      'revenue': revenue,
      'orders': orders.length,
      // Profiles also contains the owner/admin account.
      'customers': profiles.where((row) => row['role'] == 'customer').length,
      'products': products.length,
      'lowStock': lowStock,
    };
  }
}
