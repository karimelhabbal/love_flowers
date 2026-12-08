import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../core/error/result.dart';
import '../../domain/entities/flower_type.dart';
import '../../../features/catalog/domain/entities/store_content.dart';
import '../../../features/catalog/domain/entities/store_settings.dart';
import '../../../features/catalog/domain/services/store_copy.dart';
import '../../domain/entities/media_item.dart';
import '../../domain/entities/notification_audience.dart';
import '../../domain/entities/notification_template.dart';
import '../../domain/entities/product_addon.dart';
import '../../domain/entities/product_option_group.dart';
import '../../domain/entities/product_variant.dart';
import '../../domain/repositories/admin_repository.dart';
import '../../../features/catalog/domain/entities/category.dart';
import '../../../features/orders/domain/entities/address.dart';
import '../../../features/catalog/domain/entities/product.dart';
import '../../../features/catalog/domain/entities/store_location.dart';
import '../../../features/orders/domain/entities/order.dart';
import 'admin_state.dart';

class AdminCubit extends Cubit<AdminState> {
  AdminCubit(this._repository) : super(const AdminState());

  final AdminRepository _repository;

  /// Push a successful dashboard edit to the storefront copy cache so the
  /// customer screens change without a restart.
  Future<void> _refreshStoreCopy() async {
    if (!di.sl.isRegistered<StoreCopy>()) return;
    try {
      await di.sl<StoreCopy>().load();
    } catch (_) {
      // The storefront keeps its last known copy; the save itself succeeded.
    }
  }

  /// Called when the signed-in account changes so customer names, phone
  /// numbers and order details never survive a sign-out in memory.
  void reset() {
    if (!isClosed) emit(const AdminState());
  }

  Future<void> loadDashboard() async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    // These reads are independent; awaiting them one by one made the dashboard
    // wait for the sum of three network round trips.
    final results = await Future.wait<dynamic>([
      _repository.getDashboardStats(),
      _repository.getOrders(),
      _repository.getProducts(),
    ]);
    final stats = results[0] as Result<Map<String, num>>;
    final orders = results[1] as Result<List<OrderEntity>>;
    final products = results[2] as Result<List<ProductEntity>>;

    String? error;
    stats.fold((_) {}, (failure) => error = failure.message);
    orders.fold((_) {}, (failure) => error ??= failure.message);
    products.fold((_) {}, (failure) => error ??= failure.message);
    if (error != null) {
      emit(AdminState(status: AdminStatus.failure, message: error));
      return;
    }

    emit(
      state.copyWith(
        status: AdminStatus.ready,
        stats: stats.valueOrNull ?? const {},
        orders: orders.valueOrNull ?? const [],
        products: products.valueOrNull ?? const [],
      ),
    );
  }

  Future<void> loadProducts() async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final products = await _repository.getProducts();
    final categories = await _repository.getCategories();

    String? error;
    products.fold((_) {}, (failure) => error = failure.message);
    categories.fold((_) {}, (failure) => error ??= failure.message);
    if (error != null) {
      emit(state.copyWith(status: AdminStatus.failure, message: error));
      return;
    }

    emit(
      state.copyWith(
        status: AdminStatus.ready,
        products: products.valueOrNull ?? const [],
        categories: categories.valueOrNull ?? const [],
      ),
    );
  }

  Future<void> loadCategories() async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final result = await _repository.getCategories();
    result.fold(
      (categories) => emit(
        state.copyWith(status: AdminStatus.ready, categories: categories),
      ),
      (failure) => emit(
        state.copyWith(status: AdminStatus.failure, message: failure.message),
      ),
    );
  }

  Future<void> loadOrders() async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final result = await _repository.getOrders();
    result.fold(
      (orders) =>
          emit(state.copyWith(status: AdminStatus.ready, orders: orders)),
      (failure) => emit(
        state.copyWith(status: AdminStatus.failure, message: failure.message),
      ),
    );
  }

  Future<void> loadCustomers() async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final result = await _repository.getCustomers();
    result.fold(
      (customers) =>
          emit(state.copyWith(status: AdminStatus.ready, customers: customers)),
      (failure) => emit(
        state.copyWith(status: AdminStatus.failure, message: failure.message),
      ),
    );
  }

  Future<String?> uploadImage({
    required Uint8List bytes,
    required String fileName,
    required String folder,
  }) async {
    final result = await _repository.uploadImage(
      bytes: bytes,
      fileName: fileName,
      folder: folder,
    );
    return result.fold((path) => path, (failure) {
      emit(state.copyWith(message: failure.message));
      return null;
    });
  }

  Future<void> loadMedia() async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final result = await _repository.getMediaItems();
    final owners = await _repository.getFlowerTypeOwners();
    String? error;
    result.fold((_) {}, (failure) => error = failure.message);
    owners.fold((_) {}, (failure) => error ??= failure.message);
    if (error != null) {
      emit(state.copyWith(status: AdminStatus.failure, message: error));
      return;
    }
    emit(
      state.copyWith(
        status: AdminStatus.ready,
        mediaItems: result.valueOrNull ?? const [],
        flowerTypeOwners: owners.valueOrNull ?? const [],
      ),
    );
  }

  /// The manual composer owns no remote list; clear a previous tab's error
  /// without issuing a network request.
  void showManualNotifications() {
    if (!isClosed) {
      emit(state.copyWith(status: AdminStatus.ready, clearMessage: true));
    }
  }

  Future<void> loadStoreSettings() async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final result = await _repository.getStoreSettings();
    result.fold(
      (settings) => emit(
        state.copyWith(status: AdminStatus.ready, storeSettings: settings),
      ),
      (failure) => emit(
        state.copyWith(status: AdminStatus.failure, message: failure.message),
      ),
    );
  }

  Future<bool> saveStoreSettings(StoreSettingsEntity settings) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.saveStoreSettings(settings);
    return result.fold(
      (_) async {
        await loadStoreSettings();
        await _refreshStoreCopy();
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<void> loadContentBlocks() async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final result = await _repository.getContentBlocks();
    result.fold(
      (items) =>
          emit(state.copyWith(status: AdminStatus.ready, contentBlocks: items)),
      (failure) => emit(
        state.copyWith(status: AdminStatus.failure, message: failure.message),
      ),
    );
  }

  Future<bool> saveContentBlock(StoreContentEntity block) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.saveContentBlock(block);
    return result.fold(
      (_) async {
        await loadContentBlocks();
        await _refreshStoreCopy();
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<bool> deleteContentBlock(String key) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.deleteContentBlock(key);
    return result.fold(
      (_) async {
        await loadContentBlocks();
        await _refreshStoreCopy();
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<void> loadProductVariants(String productId) async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final result = await _repository.getProductVariants(productId);
    result.fold(
      (items) => emit(
        state.copyWith(status: AdminStatus.ready, productVariants: items),
      ),
      (failure) => emit(
        state.copyWith(status: AdminStatus.failure, message: failure.message),
      ),
    );
  }

  Future<bool> saveProductVariant(ProductVariantEntity variant) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.saveProductVariant(variant);
    return result.fold(
      (_) async {
        await loadProductVariants(variant.productId);
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<bool> deleteProductVariant(ProductVariantEntity variant) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.deleteProductVariant(variant.id);
    return result.fold(
      (_) async {
        await loadProductVariants(variant.productId);
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<void> loadProductAddons(String productId) async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final addons = await _repository.getProductAddons(productId);
    final variants = await _repository.getAddonVariants();
    String? error;
    addons.fold((_) {}, (failure) => error = failure.message);
    variants.fold((_) {}, (failure) => error ??= failure.message);
    if (error != null) {
      emit(state.copyWith(status: AdminStatus.failure, message: error));
      return;
    }
    emit(
      state.copyWith(
        status: AdminStatus.ready,
        productAddons: addons.valueOrNull ?? const [],
        addonVariants: variants.valueOrNull ?? const [],
      ),
    );
  }

  Future<bool> saveProductAddon(ProductAddonEntity addon) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.saveProductAddon(addon);
    return result.fold(
      (_) async {
        await loadProductAddons(addon.productId);
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<bool> deleteProductAddon(ProductAddonEntity addon) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.deleteProductAddon(addon.id);
    return result.fold(
      (_) async {
        await loadProductAddons(addon.productId);
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<void> loadProductOptionGroups(String productId) async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final result = await _repository.getProductOptionGroups(productId);
    result.fold(
      (items) => emit(
        state.copyWith(status: AdminStatus.ready, productOptionGroups: items),
      ),
      (failure) => emit(
        state.copyWith(status: AdminStatus.failure, message: failure.message),
      ),
    );
  }

  Future<bool> saveProductOptionGroup(ProductOptionGroupEntity group) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.saveProductOptionGroup(group);
    return result.fold(
      (_) async {
        await loadProductOptionGroups(group.productId);
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<bool> deleteProductOptionGroup(ProductOptionGroupEntity group) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.deleteProductOptionGroup(group.id);
    return result.fold(
      (_) async {
        await loadProductOptionGroups(group.productId);
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<bool> saveProductOptionValue(
    ProductOptionValueEntity value,
    String productId,
  ) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.saveProductOptionValue(value);
    return result.fold(
      (_) async {
        await loadProductOptionGroups(productId);
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<bool> deleteProductOptionValue(
    ProductOptionValueEntity value,
    String productId,
  ) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.deleteProductOptionValue(value.id);
    return result.fold(
      (_) async {
        await loadProductOptionGroups(productId);
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<void> loadNotificationTemplates() async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final result = await _repository.getNotificationTemplates();
    result.fold(
      (items) => emit(
        state.copyWith(status: AdminStatus.ready, notificationTemplates: items),
      ),
      (failure) => emit(
        state.copyWith(status: AdminStatus.failure, message: failure.message),
      ),
    );
  }

  Future<bool> saveNotificationTemplate(
    NotificationTemplateEntity template,
  ) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.saveNotificationTemplate(template);
    return result.fold(
      (_) async {
        await loadNotificationTemplates();
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  /// Loads the recipient directory without replacing the composer with a
  /// full-screen spinner. Used by the manual notification audience picker.
  Future<void> loadNotificationRecipients() async {
    final result = await _repository.getCustomers();
    result.fold(
      (customers) =>
          emit(state.copyWith(customers: customers, clearMessage: true)),
      (failure) => emit(state.copyWith(message: failure.message)),
    );
  }

  /// Returns the recipient count on success, null on failure.
  Future<int?> sendManualNotification({
    required String titleAr,
    required String titleEn,
    required String bodyAr,
    required String bodyEn,
    required NotificationAudience audience,
    List<String> userIds = const [],
  }) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.sendBroadcastNotification(
      titleAr: titleAr,
      titleEn: titleEn,
      bodyAr: bodyAr,
      bodyEn: bodyEn,
      audience: audience,
      userIds: userIds,
    );
    return result.fold(
      (count) async {
        emit(state.copyWith(status: AdminStatus.ready, clearMessage: true));
        return count;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return null;
      },
    );
  }

  Future<void> loadFlowerTypes() async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final result = await _repository.getFlowerTypes();
    result.fold(
      (items) =>
          emit(state.copyWith(status: AdminStatus.ready, flowerTypes: items)),
      (failure) => emit(
        state.copyWith(status: AdminStatus.failure, message: failure.message),
      ),
    );
  }

  Future<bool> saveFlowerType(FlowerTypeEntity flower) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.saveFlowerType(flower);
    return result.fold(
      (_) async {
        await loadFlowerTypes();
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<bool> deleteFlowerType(String id) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.deleteFlowerType(id);
    return result.fold(
      (_) async {
        await loadFlowerTypes();
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<bool> addMediaItem({
    required MediaOwnerType type,
    required String ownerId,
    required Uint8List bytes,
    required String fileName,
    bool isPrimary = false,
  }) async {
    final folder = switch (type) {
      MediaOwnerType.product => 'products',
      MediaOwnerType.category => 'categories',
      MediaOwnerType.flowerType => 'flowers',
    };
    final path = await uploadImage(
      bytes: bytes,
      fileName: fileName,
      folder: folder,
    );
    if (path == null) return false;
    final result = await _repository.addMedia(
      type: type,
      ownerId: ownerId,
      storagePath: path,
      isPrimary: isPrimary,
    );
    return result.fold(
      (_) async {
        await loadMedia();
        return true;
      },
      (failure) async {
        emit(state.copyWith(message: failure.message));
        return false;
      },
    );
  }

  Future<bool> replaceMediaItem({
    required MediaItem item,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final folder = switch (item.type) {
      MediaOwnerType.product => 'products',
      MediaOwnerType.category => 'categories',
      MediaOwnerType.flowerType => 'flowers',
    };
    final path = await uploadImage(
      bytes: bytes,
      fileName: fileName,
      folder: folder,
    );
    if (path == null) return false;
    final result = await _repository.replaceMedia(
      item: item,
      storagePath: path,
    );
    return result.fold(
      (_) async {
        await loadMedia();
        return true;
      },
      (failure) async {
        emit(state.copyWith(message: failure.message));
        return false;
      },
    );
  }

  Future<bool> deleteMediaItem(MediaItem item) async {
    final result = await _repository.deleteMedia(item);
    return result.fold(
      (_) async {
        await loadMedia();
        return true;
      },
      (failure) async {
        emit(state.copyWith(message: failure.message));
        return false;
      },
    );
  }

  Future<bool> updateProductImage({
    required String id,
    String? altTextAr,
    String? altTextEn,
    bool makePrimary = false,
  }) async {
    final result = await _repository.updateProductImage(
      id: id,
      altTextAr: altTextAr,
      altTextEn: altTextEn,
      makePrimary: makePrimary,
    );
    return result.fold(
      (_) async {
        await loadMedia();
        return true;
      },
      (failure) async {
        emit(state.copyWith(message: failure.message));
        return false;
      },
    );
  }

  /// Swaps an image with its neighbour in the owner's gallery order.
  Future<bool> moveProductImage(MediaItem item, int offset) async {
    if (item.type != MediaOwnerType.product) return false;
    final siblings = state.mediaItems
        .where(
          (candidate) =>
              candidate.type == MediaOwnerType.product &&
              candidate.ownerId == item.ownerId,
        )
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final index = siblings.indexWhere((candidate) => candidate.id == item.id);
    final target = index + offset;
    if (index < 0 || target < 0 || target >= siblings.length) return false;
    final neighbour = siblings[target];

    final first = await _repository.updateProductImage(
      id: item.id,
      sortOrder: neighbour.sortOrder,
    );
    if (first.isFailure) {
      emit(state.copyWith(message: first.errorOrNull?.message));
      return false;
    }
    final second = await _repository.updateProductImage(
      id: neighbour.id,
      sortOrder: item.sortOrder,
    );
    if (second.isFailure) {
      emit(state.copyWith(message: second.errorOrNull?.message));
      return false;
    }
    await loadMedia();
    return true;
  }

  Future<void> loadManualOrderData() async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final customers = await _repository.getCustomers();
    final products = await _repository.getProducts();
    final zones = await _repository.getZones();
    String? error;
    customers.fold((_) {}, (failure) => error = failure.message);
    products.fold((_) {}, (failure) => error ??= failure.message);
    zones.fold((_) {}, (failure) => error ??= failure.message);
    if (error != null) {
      emit(state.copyWith(status: AdminStatus.failure, message: error));
      return;
    }
    emit(
      state.copyWith(
        status: AdminStatus.ready,
        customers: customers.valueOrNull ?? const [],
        products: products.valueOrNull ?? const [],
        zones: zones.valueOrNull ?? const [],
      ),
    );
  }

  Future<String?> createManualOrder({
    required String customerId,
    required Map<String, dynamic> address,
    required List<Map<String, dynamic>> items,
    required String checkoutKey,
    required String deliveryDate,
    required String deliveryTimeSlot,
    String? customerNotes,
  }) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.createManualOrder(
      customerId: customerId,
      address: address,
      items: items,
      checkoutKey: checkoutKey,
      deliveryDate: deliveryDate,
      deliveryTimeSlot: deliveryTimeSlot,
      customerNotes: customerNotes,
    );
    return result.fold(
      (number) {
        emit(state.copyWith(status: AdminStatus.ready));
        return number;
      },
      (failure) {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return null;
      },
    );
  }

  Future<void> loadFlowerStock() async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final products = await _repository.getProducts();
    final stock = await _repository.getFlowerStock();
    final logs = await _repository.getColdStorageLogs();

    String? error;
    products.fold((_) {}, (failure) => error = failure.message);
    stock.fold((_) {}, (failure) => error ??= failure.message);
    logs.fold((_) {}, (failure) => error ??= failure.message);
    if (error != null) {
      emit(state.copyWith(status: AdminStatus.failure, message: error));
      return;
    }
    emit(
      state.copyWith(
        status: AdminStatus.ready,
        products: products.valueOrNull ?? const [],
        flowerStock: stock.valueOrNull ?? const [],
        coldStorageLogs: logs.valueOrNull ?? const [],
      ),
    );
  }

  Future<bool> addColdStorageLog({
    required double temperatureC,
    int? humidityPercent,
    String note = '',
  }) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.addColdStorageLog(
      temperatureC: temperatureC,
      humidityPercent: humidityPercent,
      note: note,
    );
    return result.fold(
      (log) {
        emit(
          state.copyWith(
            status: AdminStatus.ready,
            coldStorageLogs: [log, ...state.coldStorageLogs],
          ),
        );
        return true;
      },
      (failure) {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<bool> updateFlowerStockQuantity(String id, int quantity) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.updateFlowerStockQuantity(id, quantity);
    return result.fold(
      (updated) {
        final stock =
            state.flowerStock
                .map((item) => item.id == updated.id ? updated : item)
                .toList()
              ..sort((a, b) => a.quantity.compareTo(b.quantity));
        emit(state.copyWith(status: AdminStatus.ready, flowerStock: stock));
        return true;
      },
      (failure) {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<void> loadZones() async {
    emit(state.copyWith(status: AdminStatus.loading, clearMessage: true));
    final result = await _repository.getZones();
    result.fold(
      (zones) => emit(state.copyWith(status: AdminStatus.ready, zones: zones)),
      (failure) => emit(
        state.copyWith(status: AdminStatus.failure, message: failure.message),
      ),
    );
  }

  Future<bool> saveZone(DeliveryZoneEntity zone) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.saveZone(zone);
    return result.fold(
      (saved) {
        final list = List<DeliveryZoneEntity>.from(state.zones);
        final index = list.indexWhere((item) => item.id == saved.id);
        if (index == -1) {
          list.add(saved);
        } else {
          list[index] = saved;
        }
        emit(state.copyWith(status: AdminStatus.ready, zones: list));
        return true;
      },
      (failure) {
        emit(
          state.copyWith(status: AdminStatus.failure, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<void> deleteZone(String id) async {
    final result = await _repository.deleteZone(id);
    result.fold(
      (_) => loadZones(),
      (failure) => emit(state.copyWith(message: failure.message)),
    );
  }

  Future<bool> saveProduct(ProductEntity product) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.saveProduct(product);
    return result.fold(
      (saved) {
        final list = List<ProductEntity>.from(state.products);
        final index = list.indexWhere((item) => item.id == saved.id);
        if (index == -1) {
          list.insert(0, saved);
        } else {
          list[index] = saved;
        }
        emit(state.copyWith(status: AdminStatus.ready, products: list));
        return true;
      },
      (failure) {
        emit(
          state.copyWith(status: AdminStatus.failure, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<void> deleteProduct(String id) async {
    final result = await _repository.deleteProduct(id);
    result.fold(
      (_) => emit(
        state.copyWith(
          products: state.products
              .map(
                (product) => product.id == id
                    ? product.copyWith(isActive: false)
                    : product,
              )
              .toList(),
        ),
      ),
      (failure) => emit(state.copyWith(message: failure.message)),
    );
  }

  Future<bool> saveCategory(CategoryEntity category) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.saveCategory(category);
    return result.fold(
      (saved) {
        final list = List<CategoryEntity>.from(state.categories);
        final index = list.indexWhere((item) => item.id == saved.id);
        if (index == -1) {
          list.add(saved);
        } else {
          list[index] = saved;
        }
        emit(state.copyWith(status: AdminStatus.ready, categories: list));
        return true;
      },
      (failure) {
        emit(
          state.copyWith(status: AdminStatus.failure, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<bool> deleteCategory(String id) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.deleteCategory(id);
    return result.fold(
      (_) {
        emit(
          state.copyWith(
            status: AdminStatus.ready,
            categories: state.categories
                .where((category) => category.id != id)
                .toList(),
          ),
        );
        return true;
      },
      (failure) {
        emit(
          state.copyWith(status: AdminStatus.failure, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<bool> setOrderStatus(String orderId, OrderStatus status) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.setOrderStatus(orderId, status);
    return result.fold<bool>(
      (updated) {
        emit(
          state.copyWith(
            status: AdminStatus.ready,
            orders: state.orders
                .map((order) => order.id == updated.id ? updated : order)
                .toList(),
          ),
        );
        return true;
      },
      (failure) {
        emit(
          state.copyWith(status: AdminStatus.failure, message: failure.message),
        );
        return false;
      },
    );
  }

  Future<bool> setOrderFulfillment({
    required String orderId,
    required String fulfillmentType,
    required double deliveryFee,
    String? pickupBranchId,
  }) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.setOrderFulfillment(
      orderId: orderId,
      fulfillmentType: fulfillmentType,
      deliveryFee: deliveryFee,
      pickupBranchId: pickupBranchId,
    );
    return result.fold(
      (_) async {
        await loadOrders();
        return true;
      },
      (failure) async {
        emit(
          state.copyWith(status: AdminStatus.ready, message: failure.message),
        );
        return false;
      },
    );
  }

  /// Loads the shop row the settings tab edits. Failure stays silent: the
  /// customer app is unaffected and the tab can still show delivery zones.
  Future<void> loadStoreLocation() async {
    final result = await _repository.getStoreLocation();
    result.fold((location) {
      if (location != null) {
        emit(state.copyWith(storeLocation: location, clearMessage: true));
      }
    }, (failure) => emit(state.copyWith(message: failure.message)));
  }

  Future<bool> saveStoreLocation(StoreLocation location) async {
    emit(state.copyWith(status: AdminStatus.saving, clearMessage: true));
    final result = await _repository.saveStoreLocation(location);
    return result.fold(
      (saved) {
        emit(state.copyWith(status: AdminStatus.ready, storeLocation: saved));
        return true;
      },
      (failure) {
        emit(
          state.copyWith(status: AdminStatus.failure, message: failure.message),
        );
        return false;
      },
    );
  }
}
