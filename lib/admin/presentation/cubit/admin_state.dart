import 'package:equatable/equatable.dart';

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
import '../../domain/entities/notification_template.dart';
import '../../domain/entities/product_addon.dart';
import '../../domain/entities/product_option_group.dart';
import '../../domain/entities/product_variant.dart';
import '../../../features/catalog/domain/entities/store_settings.dart';
import '../../../features/catalog/domain/entities/store_content.dart';

enum AdminStatus { initial, loading, ready, failure, saving }

class AdminState extends Equatable {
  const AdminState({
    this.status = AdminStatus.initial,
    this.products = const [],
    this.categories = const [],
    this.orders = const [],
    this.customers = const [],
    this.zones = const [],
    this.flowerStock = const [],
    this.coldStorageLogs = const [],
    this.mediaItems = const [],
    this.flowerTypeOwners = const [],
    this.flowerTypes = const [],
    this.contentBlocks = const [],
    this.notificationTemplates = const [],
    this.productVariants = const [],
    this.storeSettings = const StoreSettingsEntity(),
    this.productOptionGroups = const [],
    this.productAddons = const [],
    this.addonVariants = const [],
    this.storeLocation,
    this.stats = const {},
    this.message,
  });

  final AdminStatus status;
  final List<ProductEntity> products;
  final List<CategoryEntity> categories;
  final List<OrderEntity> orders;
  final List<AppUser> customers;
  final List<DeliveryZoneEntity> zones;
  final List<FlowerStockEntity> flowerStock;
  final List<ColdStorageLogEntity> coldStorageLogs;
  final List<MediaItem> mediaItems;
  final List<MediaOwnerOption> flowerTypeOwners;
  final List<FlowerTypeEntity> flowerTypes;
  final List<StoreContentEntity> contentBlocks;
  final List<NotificationTemplateEntity> notificationTemplates;
  final List<ProductVariantEntity> productVariants;
  final StoreSettingsEntity storeSettings;
  final List<ProductOptionGroupEntity> productOptionGroups;
  final List<ProductAddonEntity> productAddons;
  final List<AddonVariantOption> addonVariants;
  final StoreLocation? storeLocation;
  final Map<String, num> stats;
  final String? message;

  List<ProductEntity> get lowStockProducts =>
      products.where((product) => product.stock <= 5).toList();

  AdminState copyWith({
    AdminStatus? status,
    List<ProductEntity>? products,
    List<CategoryEntity>? categories,
    List<OrderEntity>? orders,
    List<AppUser>? customers,
    List<DeliveryZoneEntity>? zones,
    List<FlowerStockEntity>? flowerStock,
    List<ColdStorageLogEntity>? coldStorageLogs,
    List<MediaItem>? mediaItems,
    List<MediaOwnerOption>? flowerTypeOwners,
    List<FlowerTypeEntity>? flowerTypes,
    List<StoreContentEntity>? contentBlocks,
    List<NotificationTemplateEntity>? notificationTemplates,
    List<ProductVariantEntity>? productVariants,
    StoreSettingsEntity? storeSettings,
    List<ProductOptionGroupEntity>? productOptionGroups,
    List<ProductAddonEntity>? productAddons,
    List<AddonVariantOption>? addonVariants,
    StoreLocation? storeLocation,
    Map<String, num>? stats,
    String? message,
    bool clearMessage = false,
  }) {
    return AdminState(
      status: status ?? this.status,
      products: products ?? this.products,
      categories: categories ?? this.categories,
      orders: orders ?? this.orders,
      customers: customers ?? this.customers,
      zones: zones ?? this.zones,
      flowerStock: flowerStock ?? this.flowerStock,
      coldStorageLogs: coldStorageLogs ?? this.coldStorageLogs,
      mediaItems: mediaItems ?? this.mediaItems,
      flowerTypeOwners: flowerTypeOwners ?? this.flowerTypeOwners,
      flowerTypes: flowerTypes ?? this.flowerTypes,
      contentBlocks: contentBlocks ?? this.contentBlocks,
      notificationTemplates:
          notificationTemplates ?? this.notificationTemplates,
      productVariants: productVariants ?? this.productVariants,
      productOptionGroups: productOptionGroups ?? this.productOptionGroups,
      productAddons: productAddons ?? this.productAddons,
      addonVariants: addonVariants ?? this.addonVariants,
      storeLocation: storeLocation ?? this.storeLocation,
      stats: stats ?? this.stats,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [
    status,
    products,
    categories,
    orders,
    customers,
    zones,
    flowerStock,
    coldStorageLogs,
    mediaItems,
    flowerTypeOwners,
    flowerTypes,
    contentBlocks,
    notificationTemplates,
    productVariants,
    storeSettings,
    productOptionGroups,
    productAddons,
    addonVariants,
    storeLocation,
    stats,
    message,
  ];
}
