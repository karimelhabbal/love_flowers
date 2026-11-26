import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../catalog/data/datasources/product_row_decorator.dart';
import '../../domain/entities/cart_item.dart';

class CartRemoteDataSource {
  CartRemoteDataSource(this._client, this._decorator);

  final SupabaseClient? _client;
  final ProductRowDecorator _decorator;

  SupabaseClient get _db {
    final client = _client;
    if (client == null || !AppConstants.isSupabaseConfigured) {
      throw StateError('Supabase is not configured');
    }
    return client;
  }

  String get _userId {
    final id = _db.auth.currentUser?.id;
    if (id == null) throw StateError('Not signed in');
    return id;
  }

  Future<String> _cartId() async {
    final existing = await _db
        .from('carts')
        .select('id')
        .eq('customer_id', _userId)
        .eq('is_active', true)
        .order('created_at', ascending: false)
        .limit(1);
    if (existing.isNotEmpty) return existing.first['id'] as String;

    final branch = await _db
        .from('branches')
        .select('id')
        .eq('is_active', true)
        .eq('is_default', true)
        .maybeSingle();
    final created = await _db
        .from('carts')
        .insert(<String, dynamic>{
          'customer_id': _userId,
          'is_active': true,
          if (branch?['id'] != null) 'branch_id': branch!['id'],
        })
        .select('id')
        .single();
    return created['id'] as String;
  }

  Future<List<CartItemEntity>> getCart() async {
    // A guest has no server cart. Return an empty one instead of failing.
    if (_db.auth.currentUser == null) return const [];
    final cartId = await _cartId();
    final rows = _rows(
      await _db
          .from('cart_items')
          .select('*')
          .eq('cart_id', cartId)
          .order('created_at'),
    );
    if (rows.isEmpty) return const [];

    final itemIds = rows
        .map((row) => row['id'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final productIds = rows
        .map((row) => row['product_id'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final cartVariantIds = rows
        .map((row) => row['variant_id'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    final childResults = await Future.wait([
      _db
          .from('cart_item_options')
          .select('*')
          .inFilter('cart_item_id', itemIds),
      _db
          .from('cart_item_flowers')
          .select('*')
          .inFilter('cart_item_id', itemIds),
      _db
          .from('cart_item_addons')
          .select('*')
          .inFilter('cart_item_id', itemIds),
    ]);
    final optionRows = _rows(childResults[0]);
    final flowerRows = _rows(childResults[1]);
    final addonRows = _rows(childResults[2]);

    final optionIds = optionRows
        .map((row) => row['option_id'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final flowerIds = flowerRows
        .map((row) => row['flower_type_id'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final addonVariantIds = addonRows
        .map((row) => row['addon_variant_id'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final allVariantIds = <String>{
      ...cartVariantIds,
      ...addonVariantIds,
    }.toList();

    final empty = <Map<String, dynamic>>[];
    final lookups = await Future.wait<dynamic>([
      if (optionIds.isEmpty)
        Future.value(empty)
      else
        _db
            .from('product_options')
            .select('id, name_ar, name_en, price_delta_egp')
            .inFilter('id', optionIds),
      if (flowerIds.isEmpty)
        Future.value(empty)
      else
        _db
            .from('flower_types')
            .select('id, name_ar, name_en, base_price_egp')
            .inFilter('id', flowerIds),
      if (addonVariantIds.isEmpty)
        Future.value(empty)
      else
        _db
            .from('product_addons')
            .select('product_id, addon_variant_id, price_override_egp')
            .inFilter('addon_variant_id', addonVariantIds),
      if (allVariantIds.isEmpty)
        Future.value(empty)
      else
        _db
            .from('product_variants')
            .select('id, name_ar, name_en, price_egp')
            .inFilter('id', allVariantIds),
      if (flowerIds.isEmpty)
        Future.value(empty)
      else
        _db
            .from('product_flower_options')
            .select('product_id, flower_type_id, price_override_egp')
            .inFilter('product_id', productIds)
            .inFilter('flower_type_id', flowerIds),
    ]);

    final optionById = <String, Map<String, dynamic>>{
      for (final row in _rows(lookups[0])) (row['id'] as String? ?? ''): row,
    };
    final flowerById = <String, Map<String, dynamic>>{
      for (final row in _rows(lookups[1])) (row['id'] as String? ?? ''): row,
    };
    final addonByVariant = <String, Map<String, dynamic>>{
      for (final row in _rows(lookups[2]))
        (row['addon_variant_id'] as String? ?? ''): row,
    };
    final variantById = <String, Map<String, dynamic>>{
      for (final row in _rows(lookups[3])) (row['id'] as String? ?? ''): row,
    };
    final flowerPriceByKey = <String, double>{
      for (final row in _rows(lookups[4]))
        '${row['product_id']}|${row['flower_type_id']}':
            (row['price_override_egp'] as num?)?.toDouble() ?? 0,
    };

    final products = await _decorator.fetchByIds(productIds);
    final productsById = <String, dynamic>{
      for (final product in products) product.id: product,
    };

    return rows.map((row) {
      final itemId = row['id'] as String? ?? '';
      final productId = row['product_id'] as String? ?? '';
      final variantId = row['variant_id'] as String? ?? '';
      final variant = variantById[variantId];
      final selections = <CartSelection>[];

      for (final child in optionRows) {
        if (child['cart_item_id'] != itemId) continue;
        final option = optionById[child['option_id'] as String? ?? ''];
        if (option == null) continue;
        selections.add(
          CartSelection(
            id: option['id'] as String? ?? '',
            labelAr: option['name_ar'] as String? ?? '',
            labelEn: option['name_en'] as String? ?? '',
            amount: (option['price_delta_egp'] as num?)?.toDouble() ?? 0,
          ),
        );
      }

      for (final child in flowerRows) {
        if (child['cart_item_id'] != itemId) continue;
        final flowerId = child['flower_type_id'] as String? ?? '';
        final flower = flowerById[flowerId];
        if (flower == null) continue;
        final price =
            flowerPriceByKey['$productId|$flowerId'] ??
            (flower['base_price_egp'] as num?)?.toDouble() ??
            0;
        final quantity = (child['quantity'] as num?)?.toInt() ?? 0;
        selections.add(
          CartSelection(
            id: flowerId,
            labelAr: flower['name_ar'] as String? ?? '',
            labelEn: flower['name_en'] as String? ?? '',
            amount: price * quantity,
          ),
        );
      }

      for (final child in addonRows) {
        if (child['cart_item_id'] != itemId) continue;
        final addonVariantId = child['addon_variant_id'] as String? ?? '';
        final addonVariant = variantById[addonVariantId];
        final override = addonByVariant[addonVariantId]?['price_override_egp'];
        final price =
            (override as num?)?.toDouble() ??
            (addonVariant?['price_egp'] as num?)?.toDouble() ??
            0;
        final quantity = (child['quantity'] as num?)?.toInt() ?? 0;
        selections.add(
          CartSelection(
            id: addonVariantId,
            labelAr: addonVariant?['name_ar'] as String? ?? '',
            labelEn: addonVariant?['name_en'] as String? ?? '',
            amount: price * quantity,
          ),
        );
      }

      final map = Map<String, dynamic>.from(row)
        ..['base_price'] = (variant?['price_egp'] as num?)?.toDouble() ?? 0
        ..['variant_name_ar'] = variant?['name_ar'] as String? ?? ''
        ..['variant_name_en'] = variant?['name_en'] as String? ?? ''
        ..['selections'] = selections;
      return CartItemEntity.fromMap(map, product: productsById[productId]);
    }).toList();
  }

  Future<CartItemEntity> addToCart({
    required String productId,
    int quantity = 1,
    String giftMessage = '',
    bool giftWrap = false,
    String? variantId,
    List<String>? optionIds,
    Map<String, int>? flowers,
    Map<String, int>? addons,
  }) async {
    final cartId = await _cartId();
    final resolvedVariantId = variantId ?? await _defaultVariantId(productId);
    final hasSelections =
        (optionIds?.isNotEmpty ?? false) ||
        (flowers?.isNotEmpty ?? false) ||
        (addons?.isNotEmpty ?? false);
    Map<String, dynamic>? reusableItem;
    if (!hasSelections) {
      final candidates = _rows(
        await _db
            .from('cart_items')
            .select('*')
            .eq('cart_id', cartId)
            .eq('product_id', productId)
            .eq('variant_id', resolvedVariantId)
            .eq('gift_wrap', giftWrap)
            .eq('gift_message', giftMessage),
      );
      if (candidates.isNotEmpty) {
        final itemIds = candidates
            .map((row) => row['id'] as String? ?? '')
            .where((id) => id.isNotEmpty)
            .toList();
        final childRows = await Future.wait([
          _db
              .from('cart_item_options')
              .select('cart_item_id')
              .inFilter('cart_item_id', itemIds),
          _db
              .from('cart_item_flowers')
              .select('cart_item_id')
              .inFilter('cart_item_id', itemIds),
          _db
              .from('cart_item_addons')
              .select('cart_item_id')
              .inFilter('cart_item_id', itemIds),
        ]);
        final customizedItems = <String>{
          for (final rows in childRows)
            for (final row in _rows(rows))
              if (row['cart_item_id'] is String) row['cart_item_id'] as String,
        };
        for (final candidate in candidates) {
          final id = candidate['id'] as String? ?? '';
          if (!customizedItems.contains(id)) {
            reusableItem = candidate;
            break;
          }
        }
      }
    }

    final Map<String, dynamic> row;
    if (reusableItem != null) {
      final nextQuantity = (reusableItem['quantity'] as num?)?.toInt() ?? 0;
      row = Map<String, dynamic>.from(
        await _db
            .from('cart_items')
            .update(<String, dynamic>{'quantity': nextQuantity + quantity})
            .eq('id', reusableItem['id'] as String)
            .select('*')
            .single(),
      );
    } else {
      row = Map<String, dynamic>.from(
        await _db
            .from('cart_items')
            .insert(<String, dynamic>{
              'cart_id': cartId,
              'product_id': productId,
              'variant_id': resolvedVariantId,
              'quantity': quantity < 1 ? 1 : quantity,
              'gift_message': giftMessage,
              'gift_wrap': giftWrap,
            })
            .select('*')
            .single(),
      );
    }

    final itemId = row['id'] as String;
    if (optionIds != null && optionIds.isNotEmpty) {
      await _db.from('cart_item_options').insert([
        for (final optionId in optionIds)
          <String, dynamic>{'cart_item_id': itemId, 'option_id': optionId},
      ]);
    }
    if (flowers != null && flowers.isNotEmpty) {
      await _db.from('cart_item_flowers').insert([
        for (final entry in flowers.entries)
          <String, dynamic>{
            'cart_item_id': itemId,
            'flower_type_id': entry.key,
            'quantity': entry.value < 1 ? 1 : entry.value,
          },
      ]);
    }
    if (addons != null && addons.isNotEmpty) {
      await _db.from('cart_item_addons').insert([
        for (final entry in addons.entries)
          <String, dynamic>{
            'cart_item_id': itemId,
            'addon_variant_id': entry.key,
            'quantity': entry.value < 1 ? 1 : entry.value,
          },
      ]);
    }

    final products = await _decorator.fetchByIds([productId]);
    return CartItemEntity.fromMap(
      row,
      product: products.isEmpty ? null : products.first,
    );
  }

  Future<void> updateItem({
    required String itemId,
    int? quantity,
    String? giftMessage,
    bool? giftWrap,
  }) async {
    final payload = <String, dynamic>{
      if (quantity != null) 'quantity': quantity < 1 ? 1 : quantity,
      'gift_message': ?giftMessage,
      'gift_wrap': ?giftWrap,
    };
    if (payload.isEmpty) return;
    await _db.from('cart_items').update(payload).eq('id', itemId);
  }

  Future<void> removeItem(String itemId) =>
      _db.from('cart_items').delete().eq('id', itemId);

  Future<void> clearCart() async {
    final cartId = await _cartId();
    await _db.from('cart_items').delete().eq('cart_id', cartId);
  }

  Future<String> currentCartId() => _cartId();

  static List<Map<String, dynamic>> _rows(dynamic value) {
    if (value is! List) return const <Map<String, dynamic>>[];
    return value
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }

  Future<String> _defaultVariantId(String productId) async {
    final row = await _db
        .from('product_variants')
        .select('id')
        .eq('product_id', productId)
        .eq('is_active', true)
        .order('is_default', ascending: false)
        .limit(1)
        .maybeSingle();
    if (row == null) {
      throw StateError('No active variant for this product');
    }
    return row['id'] as String;
  }
}
