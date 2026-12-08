import '../../../core/error/result.dart';
import '../../../features/auth/domain/entities/app_user.dart';
import '../../../features/catalog/domain/entities/category.dart';
import '../../../features/catalog/domain/entities/product.dart';
import '../../../features/catalog/domain/entities/store_location.dart';
import '../../../features/orders/domain/entities/address.dart';
import '../../../features/orders/domain/entities/order.dart';

import 'dart:typed_data';

import '../entities/cold_storage_log.dart';
import '../entities/flower_stock.dart';
import '../entities/flower_type.dart';
import '../entities/media_item.dart';
import '../entities/notification_audience.dart';
import '../entities/notification_template.dart';
import '../entities/product_addon.dart';
import '../entities/product_option_group.dart';
import '../entities/product_variant.dart';
import '../../../features/catalog/domain/entities/store_content.dart';
import '../../../features/catalog/domain/entities/store_settings.dart';

abstract interface class AdminRepository {
  Future<Result<List<ProductEntity>>> getProducts();

  Future<Result<ProductEntity>> saveProduct(ProductEntity product);

  Future<Result<void>> deleteProduct(String id);

  Future<Result<List<CategoryEntity>>> getCategories();

  Future<Result<CategoryEntity>> saveCategory(CategoryEntity category);

  Future<Result<void>> deleteCategory(String id);

  Future<Result<List<OrderEntity>>> getOrders();

  Future<Result<OrderEntity>> setOrderStatus(
    String orderId,
    OrderStatus status,
  );

  Future<Result<void>> setOrderFulfillment({
    required String orderId,
    required String fulfillmentType,
    required double deliveryFee,
    String? pickupBranchId,
  });

  Future<Result<List<AppUser>>> getCustomers();

  Future<Result<Map<String, num>>> getDashboardStats();

  Future<Result<List<FlowerStockEntity>>> getFlowerStock();

  Future<Result<FlowerStockEntity>> updateFlowerStockQuantity(
    String id,
    int quantity,
  );

  Future<Result<List<ColdStorageLogEntity>>> getColdStorageLogs();

  Future<Result<ColdStorageLogEntity>> addColdStorageLog({
    required double temperatureC,
    int? humidityPercent,
    String note,
  });

  Future<Result<String>> uploadImage({
    required Uint8List bytes,
    required String fileName,
    required String folder,
  });

  Future<Result<List<MediaItem>>> getMediaItems();

  Future<Result<List<MediaOwnerOption>>> getFlowerTypeOwners();

  Future<Result<StoreSettingsEntity>> getStoreSettings();

  Future<Result<void>> saveStoreSettings(StoreSettingsEntity settings);

  Future<Result<List<StoreContentEntity>>> getContentBlocks();

  Future<Result<List<ProductVariantEntity>>> getProductVariants(
    String productId,
  );

  Future<Result<void>> saveProductVariant(ProductVariantEntity variant);

  Future<Result<void>> deleteProductVariant(String id);

  Future<Result<List<ProductOptionGroupEntity>>> getProductOptionGroups(
    String productId,
  );

  Future<Result<void>> saveProductOptionGroup(ProductOptionGroupEntity group);

  Future<Result<void>> deleteProductOptionGroup(String id);

  Future<Result<void>> saveProductOptionValue(ProductOptionValueEntity value);

  Future<Result<void>> deleteProductOptionValue(String id);

  Future<Result<List<ProductAddonEntity>>> getProductAddons(String productId);

  Future<Result<List<AddonVariantOption>>> getAddonVariants();

  Future<Result<void>> saveProductAddon(ProductAddonEntity addon);

  Future<Result<void>> deleteProductAddon(String id);

  Future<Result<List<NotificationTemplateEntity>>> getNotificationTemplates();

  Future<Result<void>> saveNotificationTemplate(
    NotificationTemplateEntity template,
  );

  Future<Result<int>> sendBroadcastNotification({
    required String titleAr,
    required String titleEn,
    required String bodyAr,
    required String bodyEn,
    required NotificationAudience audience,
    List<String> userIds = const [],
  });

  Future<Result<void>> saveContentBlock(StoreContentEntity block);

  Future<Result<void>> deleteContentBlock(String key);

  Future<Result<List<FlowerTypeEntity>>> getFlowerTypes();

  Future<Result<FlowerTypeEntity>> saveFlowerType(FlowerTypeEntity flower);

  Future<Result<void>> deleteFlowerType(String id);

  Future<Result<String>> addMedia({
    required MediaOwnerType type,
    required String ownerId,
    required String storagePath,
    bool isPrimary = false,
  });

  Future<Result<void>> replaceMedia({
    required MediaItem item,
    required String storagePath,
  });

  Future<Result<void>> deleteMedia(MediaItem item);

  Future<Result<void>> updateProductImage({
    required String id,
    String? altTextAr,
    String? altTextEn,
    int? sortOrder,
    bool makePrimary = false,
  });

  Future<Result<String>> createManualOrder({
    required String customerId,
    required Map<String, dynamic> address,
    required List<Map<String, dynamic>> items,
    required String checkoutKey,
    required String deliveryDate,
    required String deliveryTimeSlot,
    String? customerNotes,
  });

  Future<Result<List<DeliveryZoneEntity>>> getZones();

  Future<Result<DeliveryZoneEntity>> saveZone(DeliveryZoneEntity zone);

  Future<Result<void>> deleteZone(String id);

  Future<Result<StoreLocation?>> getStoreLocation();

  Future<Result<StoreLocation>> saveStoreLocation(StoreLocation location);
}
