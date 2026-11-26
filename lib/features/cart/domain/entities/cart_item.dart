import 'package:equatable/equatable.dart';

import '../../../catalog/domain/entities/product.dart';

/// A priced option / flower / add-on attached to one cart line.
/// Amounts are EGP for the whole line (unit delta multiplied by its quantity).
class CartSelection extends Equatable {
  const CartSelection({
    required this.id,
    required this.labelAr,
    required this.labelEn,
    required this.amount,
  });

  final String id;
  final String labelAr;
  final String labelEn;
  final double amount;

  String label(bool isArabic) => isArabic ? labelAr : labelEn;

  @override
  List<Object?> get props => [id, labelAr, labelEn, amount];
}

class CartItemEntity extends Equatable {
  const CartItemEntity({
    required this.id,
    required this.productId,
    required this.quantity,
    this.variantId = '',
    this.variantNameAr = '',
    this.variantNameEn = '',
    this.basePrice = 0,
    this.selections = const [],
    this.giftMessage = '',
    this.giftWrap = false,
    this.product,
  });

  final String id;
  final String productId;
  final int quantity;
  final String variantId;
  final String variantNameAr;
  final String variantNameEn;

  /// Authoritative variant price from product_variants.price_egp.
  final double basePrice;
  final List<CartSelection> selections;

  final String giftMessage;
  final bool giftWrap;
  final ProductEntity? product;

  /// Matches the server-side checkout_cart calculation: variant price plus
  /// selected option deltas, flower prices and add-on prices.
  double get unitPrice {
    final base = basePrice > 0 ? basePrice : (product?.effectivePrice ?? 0);
    return base +
        selections.fold<double>(0.0, (sum, selection) => sum + selection.amount);
  }

  double get lineTotal => unitPrice * quantity;

  String? get imageUrl => product?.coverImage;
  String name(bool isArabic) => product?.name(isArabic) ?? '';
  String variantName(bool isArabic) =>
      isArabic ? variantNameAr : variantNameEn;

  factory CartItemEntity.fromMap(
    Map<String, dynamic> map, {
    ProductEntity? product,
  }) {
    final productMap = map['products'];
    if (product == null) {
      if (productMap is Map) {
        product = ProductEntity.fromMap(Map<String, dynamic>.from(productMap));
      } else if (productMap is List &&
          productMap.isNotEmpty &&
          productMap.first is Map) {
        product = ProductEntity.fromMap(
          Map<String, dynamic>.from(productMap.first as Map),
        );
      }
    }

    return CartItemEntity(
      id: map['id'] as String? ?? '',
      productId: map['product_id'] as String? ?? '',
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      variantId: map['variant_id'] as String? ?? '',
      variantNameAr: map['variant_name_ar'] as String? ?? '',
      variantNameEn: map['variant_name_en'] as String? ?? '',
      basePrice: (map['base_price'] as num?)?.toDouble() ?? 0,
      selections: (map['selections'] as List<CartSelection>?) ?? const [],
      giftMessage: map['gift_message'] as String? ?? '',
      giftWrap: map['gift_wrap'] as bool? ?? false,
      product: product,
    );
  }

  @override
  List<Object?> get props => [
        id,
        productId,
        quantity,
        variantId,
        basePrice,
        selections,
        giftMessage,
        giftWrap,
        product,
      ];
}
