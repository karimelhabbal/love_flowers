import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/network/storage_urls.dart';
import '../../domain/entities/product.dart';
import 'product_columns.dart';

/// Attaches data from product_variants, product_images, inventory and
/// categories to `products` rows. Those tables hold the real price, images,
/// stock and category names; `products` itself does not.
class ProductRowDecorator {
  ProductRowDecorator(this._client);

  final SupabaseClient? _client;

  Future<String?>? _defaultBranchIdFuture;

  /// The default branch is constant for the lifetime of the app. Reading it
  /// once avoids repeating the same round trip for every product list, cart,
  /// favorites and detail load.
  Future<String?> _defaultBranchId() async {
    final pending = _defaultBranchIdFuture;
    if (pending != null) return pending;
    final future = _fetchDefaultBranchId();
    _defaultBranchIdFuture = future;
    try {
      return await future;
    } catch (_) {
      // A transient failure must not be cached forever.
      _defaultBranchIdFuture = null;
      return null;
    }
  }

  Future<String?> _fetchDefaultBranchId() async {
    final row = await _db
        .from('branches')
        .select('id')
        .eq('is_active', true)
        .eq('is_default', true)
        .limit(1)
        .maybeSingle();
    return row?['id'] as String?;
  }

  SupabaseClient get _db {
    final client = _client;
    if (client == null) throw StateError('Supabase is not configured');
    return client;
  }

  Future<List<ProductEntity>> fetchByIds(List<String> ids) async {
    if (ids.isEmpty) return const <ProductEntity>[];
    final rows = await _db
        .from('products')
        .select(productPublicColumns)
        .inFilter('id', ids)
        .order('sort_order');
    return decorate(rows.map((row) => Map<String, dynamic>.from(row)).toList());
  }

  Future<List<ProductEntity>> decorate(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return const <ProductEntity>[];

    final productIds = rows
        .map((row) => row['id'] as String)
        .whereType<String>()
        .toList();
    if (productIds.isEmpty) return const <ProductEntity>[];

    final categoryIds = rows
        .map((row) => row['category_id'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    // These four reads do not depend on each other. Running them in one batch
    // removes three sequential network round trips per decorated list.
    final results = await Future.wait<dynamic>([
      _db
          .from('product_variants')
          .select('*')
          .inFilter('product_id', productIds)
          .eq('is_active', true)
          .order('is_default', ascending: false),
      _db
          .from('product_images')
          .select('*')
          .inFilter('product_id', productIds)
          .order('sort_order'),
      _defaultBranchId(),
      categoryIds.isEmpty
          ? Future<List<dynamic>>.value(const <dynamic>[])
          : _db
                .from('categories')
                .select('id, name_ar, name_en')
                .inFilter('id', categoryIds),
    ]);

    final variants = _rows(results[0]);
    final images = _rows(results[1]);
    final defaultBranchId = results[2] as String?;
    final categoryRows = _rows(results[3]);

    // product_variants uses `id` as its primary key (there is no
    // `variant_id` column). Reading the wrong key made every stock lookup
    // miss and rendered all products as out of stock.
    final variantIds = variants
        .map((row) => row['id'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    var inventoryRows = variantIds.isEmpty
        ? const <Map<String, dynamic>>[]
        : _rows(
            await _db
                .from('inventory')
                .select('*')
                .inFilter('variant_id', variantIds),
          );

    // Stock is per branch. Prefer the store's default branch instead of
    // summing unrelated branches, which would overstate availability.
    if (defaultBranchId != null) {
      inventoryRows = inventoryRows
          .where((row) => row['branch_id'] == defaultBranchId)
          .toList();
    }

    final variantByProduct = <String, Map<String, dynamic>>{};
    for (final row in variants) {
      final productId = row['product_id'] as String? ?? '';
      if (productId.isEmpty || variantByProduct.containsKey(productId)) {
        continue;
      }
      variantByProduct[productId] = <String, dynamic>{
        'variant_id': row['id'],
        'price_egp': row['price_egp'],
        'compare_at_price_egp': row['compare_at_price_egp'],
        'variant_name_ar': row['name_ar'],
        'variant_name_en': row['name_en'],
      };
    }

    final availableByVariant = <String, int>{};
    for (final row in inventoryRows) {
      final variantId = row['variant_id'] as String? ?? '';
      if (variantId.isEmpty) continue;
      final total = (row['quantity'] as num?)?.toInt() ?? 0;
      final reserved = (row['reserved_quantity'] as num?)?.toInt() ?? 0;
      availableByVariant[variantId] =
          (availableByVariant[variantId] ?? 0) + (total - reserved);
    }

    final imagePathsByProduct = <String, List<String>>{};
    for (final row in images) {
      final productId = row['product_id'] as String? ?? '';
      final path = row['storage_path'] as String?;
      if (productId.isEmpty || path == null || path.isEmpty) continue;
      imagePathsByProduct.putIfAbsent(productId, () => <String>[]).add(path);
    }

    final categoryById = <String, Map<String, dynamic>>{
      for (final row in categoryRows) row['id'] as String: row,
    };

    return rows.map((row) {
      final productId = row['id'] as String? ?? '';
      final variant = variantByProduct[productId];
      final variantId = variant?['variant_id'] as String? ?? '';
      final categoryId = row['category_id'] as String? ?? '';
      final category = categoryById[categoryId];
      final decorated = Map<String, dynamic>.from(row);
      final currentPrice = (variant?['price_egp'] as num?)?.toDouble() ?? 0;
      final compareAt =
          (variant?['compare_at_price_egp'] as num?)?.toDouble() ?? 0;
      final hasDiscount = compareAt > currentPrice;
      decorated['variant_id'] = variantId;
      decorated['variant_name_ar'] = variant?['variant_name_ar'] ?? '';
      decorated['variant_name_en'] = variant?['variant_name_en'] ?? '';
      // compare_at_price_egp is the old price; price_egp is the current one.
      decorated['price_egp'] = hasDiscount ? compareAt : currentPrice;
      decorated['sale_price'] = hasDiscount ? currentPrice : 0;
      decorated['stock'] = availableByVariant[variantId] ?? 0;
      decorated['image_urls'] = (imagePathsByProduct[productId] ?? const [])
          .map((path) => StorageUrls.publicUrl(path))
          .whereType<String>()
          .toList();
      decorated['category_name_ar'] = category?['name_ar'] ?? '';
      decorated['category_name_en'] = category?['name_en'] ?? '';
      return ProductEntity.fromMap(decorated);
    }).toList();
  }

  static List<Map<String, dynamic>> _rows(dynamic value) {
    if (value is! List) return const <Map<String, dynamic>>[];
    return value
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }
}
