import 'dart:typed_data';

import '../../../core/error/result.dart';
import '../../../core/utils/repository_guard.dart';
import '../../../features/auth/domain/entities/app_user.dart';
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
import '../../domain/repositories/admin_repository.dart';
import '../datasources/admin_remote_data_source.dart';

class AdminRepositoryImpl implements AdminRepository {
  AdminRepositoryImpl(this._remote);

  final AdminRemoteDataSource _remote;

  @override
  Future<Result<List<ProductEntity>>> getProducts() =>
      runSafe(_remote.getProducts);

  @override
  Future<Result<ProductEntity>> saveProduct(ProductEntity product) =>
      runSafe(() => _remote.saveProduct(product));

  @override
  Future<Result<void>> deleteProduct(String id) =>
      runSafe(() => _remote.deleteProduct(id));

  @override
  Future<Result<List<CategoryEntity>>> getCategories() =>
      runSafe(_remote.getCategories);

  @override
  Future<Result<CategoryEntity>> saveCategory(CategoryEntity category) =>
      runSafe(() => _remote.saveCategory(category));

  @override
  Future<Result<void>> deleteCategory(String id) =>
      runSafe(() => _remote.deleteCategory(id));

  @override
  Future<Result<List<OrderEntity>>> getOrders() => runSafe(_remote.getOrders);

  @override
  Future<Result<OrderEntity>> setOrderStatus(
    String orderId,
    OrderStatus status,
  ) => runSafe(() => _remote.setOrderStatus(orderId, status));

  @override
  Future<Result<void>> setOrderFulfillment({
    required String orderId,
    required String fulfillmentType,
    required double deliveryFee,
    String? pickupBranchId,
  }) => runSafe(
    () => _remote.setOrderFulfillment(
      orderId: orderId,
      fulfillmentType: fulfillmentType,
      deliveryFee: deliveryFee,
      pickupBranchId: pickupBranchId,
    ),
  );

  @override
  Future<Result<List<AppUser>>> getCustomers() => runSafe(_remote.getCustomers);

  @override
  Future<Result<Map<String, num>>> getDashboardStats() =>
      runSafe(_remote.getDashboardStats);

  @override
  @override
  Future<Result<List<FlowerStockEntity>>> getFlowerStock() =>
      runSafe(_remote.getFlowerStock);

  @override
  Future<Result<FlowerStockEntity>> updateFlowerStockQuantity(
    String id,
    int quantity,
  ) => runSafe(() => _remote.updateFlowerStockQuantity(id, quantity));

  @override
  Future<Result<List<ColdStorageLogEntity>>> getColdStorageLogs() =>
      runSafe(_remote.getColdStorageLogs);

  @override
  Future<Result<ColdStorageLogEntity>> addColdStorageLog({
    required double temperatureC,
    int? humidityPercent,
    String note = '',
  }) => runSafe(
    () => _remote.addColdStorageLog(
      temperatureC: temperatureC,
      humidityPercent: humidityPercent,
      note: note,
    ),
  );

  @override
  Future<Result<String>> uploadImage({
    required Uint8List bytes,
    required String fileName,
    required String folder,
  }) => runSafe(
    () => _remote.uploadImage(bytes: bytes, fileName: fileName, folder: folder),
  );

  @override
  Future<Result<List<MediaItem>>> getMediaItems() =>
      runSafe(_remote.getMediaItems);

  @override
  Future<Result<List<MediaOwnerOption>>> getFlowerTypeOwners() =>
      runSafe(_remote.getFlowerTypeOwners);

  @override
  Future<Result<List<FlowerTypeEntity>>> getFlowerTypes() =>
      runSafe(_remote.getFlowerTypes);

  @override
  Future<Result<FlowerTypeEntity>> saveFlowerType(FlowerTypeEntity flower) =>
      runSafe(() => _remote.saveFlowerType(flower));

  @override
  Future<Result<void>> deleteFlowerType(String id) =>
      runSafe(() => _remote.deleteFlowerType(id));
  @override
  Future<Result<List<StoreContentEntity>>> getContentBlocks() =>
      runSafe(_remote.getContentBlocks);

  @override
  Future<Result<int>> sendBroadcastNotification({
    required String titleAr,
    required String titleEn,
    required String bodyAr,
    required String bodyEn,
    required NotificationAudience audience,
    List<String> userIds = const [],
  }) =>
      runSafe(
        () => _remote.sendBroadcastNotification(
          titleAr: titleAr,
          titleEn: titleEn,
          bodyAr: bodyAr,
          bodyEn: bodyEn,
          audience: audience,
          userIds: userIds,
        ),
      );

  @override
  Future<Result<void>> saveContentBlock(StoreContentEntity block) =>
      runSafe(() => _remote.saveContentBlock(block));

  @override
  Future<Result<void>> deleteContentBlock(String key) =>
      runSafe(() => _remote.deleteContentBlock(key));
  @override
  Future<Result<List<NotificationTemplateEntity>>> getNotificationTemplates() =>
      runSafe(_remote.getNotificationTemplates);

  @override
  Future<Result<void>> saveNotificationTemplate(
    NotificationTemplateEntity template,
  ) => runSafe(() => _remote.saveNotificationTemplate(template));
  @override
  Future<Result<List<ProductVariantEntity>>> getProductVariants(
    String productId,
  ) => runSafe(() => _remote.getProductVariants(productId));

  @override
  Future<Result<void>> saveProductVariant(ProductVariantEntity variant) =>
      runSafe(() => _remote.saveProductVariant(variant));

  @override
  Future<Result<void>> deleteProductVariant(String id) =>
      runSafe(() => _remote.deleteProductVariant(id));
  @override
  Future<Result<List<ProductOptionGroupEntity>>> getProductOptionGroups(
    String productId,
  ) => runSafe(() => _remote.getProductOptionGroups(productId));

  @override
  Future<Result<void>> saveProductOptionGroup(ProductOptionGroupEntity group) =>
      runSafe(() => _remote.saveProductOptionGroup(group));

  @override
  Future<Result<void>> deleteProductOptionGroup(String id) =>
      runSafe(() => _remote.deleteProductOptionGroup(id));

  @override
  Future<Result<void>> saveProductOptionValue(ProductOptionValueEntity value) =>
      runSafe(() => _remote.saveProductOptionValue(value));

  @override
  Future<Result<void>> deleteProductOptionValue(String id) =>
      runSafe(() => _remote.deleteProductOptionValue(id));
  @override
  Future<Result<List<ProductAddonEntity>>> getProductAddons(String productId) =>
      runSafe(() => _remote.getProductAddons(productId));

  @override
  Future<Result<List<AddonVariantOption>>> getAddonVariants() =>
      runSafe(_remote.getAddonVariants);

  @override
  Future<Result<void>> saveProductAddon(ProductAddonEntity addon) =>
      runSafe(() => _remote.saveProductAddon(addon));

  @override
  Future<Result<void>> deleteProductAddon(String id) =>
      runSafe(() => _remote.deleteProductAddon(id));
  @override
  Future<Result<StoreSettingsEntity>> getStoreSettings() =>
      runSafe(_remote.getStoreSettings);

  @override
  Future<Result<void>> saveStoreSettings(StoreSettingsEntity settings) =>
      runSafe(() => _remote.saveStoreSettings(settings));
  @override
  Future<Result<String>> addMedia({
    required MediaOwnerType type,
    required String ownerId,
    required String storagePath,
    bool isPrimary = false,
  }) => runSafe(
    () => _remote.addMedia(
      type: type,
      ownerId: ownerId,
      storagePath: storagePath,
      isPrimary: isPrimary,
    ),
  );

  @override
  Future<Result<void>> replaceMedia({
    required MediaItem item,
    required String storagePath,
  }) =>
      runSafe(() => _remote.replaceMedia(item: item, storagePath: storagePath));

  @override
  Future<Result<void>> deleteMedia(MediaItem item) =>
      runSafe(() => _remote.deleteMedia(item));

  @override
  Future<Result<void>> updateProductImage({
    required String id,
    String? altTextAr,
    String? altTextEn,
    int? sortOrder,
    bool makePrimary = false,
  }) =>
      runSafe(
        () => _remote.updateProductImage(
          id: id,
          altTextAr: altTextAr,
          altTextEn: altTextEn,
          sortOrder: sortOrder,
          makePrimary: makePrimary,
        ),
      );

  @override
  Future<Result<String>> createManualOrder({
    required String customerId,
    required Map<String, dynamic> address,
    required List<Map<String, dynamic>> items,
    required String checkoutKey,
    required String deliveryDate,
    required String deliveryTimeSlot,
    String? customerNotes,
  }) => runSafe(
    () => _remote.createManualOrder(
      customerId: customerId,
      address: address,
      items: items,
      checkoutKey: checkoutKey,
      deliveryDate: deliveryDate,
      deliveryTimeSlot: deliveryTimeSlot,
      customerNotes: customerNotes,
    ),
  );

  @override
  Future<Result<List<DeliveryZoneEntity>>> getZones() =>
      runSafe(_remote.getZones);

  @override
  Future<Result<DeliveryZoneEntity>> saveZone(DeliveryZoneEntity zone) =>
      runSafe(() => _remote.saveZone(zone));

  @override
  Future<Result<void>> deleteZone(String id) =>
      runSafe(() => _remote.deleteZone(id));

  @override
  Future<Result<StoreLocation?>> getStoreLocation() =>
      runSafe(_remote.getStoreLocation);

  @override
  Future<Result<StoreLocation>> saveStoreLocation(StoreLocation location) =>
      runSafe(() => _remote.saveStoreLocation(location));
}
