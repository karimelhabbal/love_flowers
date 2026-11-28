import 'package:equatable/equatable.dart';

/// Read-only view of branch_flower_inventory joined with flower_types.
class FlowerStockEntity extends Equatable {
  const FlowerStockEntity({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.quantity,
    required this.reservedQuantity,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final int quantity;
  final int reservedQuantity;

  int get available => quantity - reservedQuantity;

  String name(bool isArabic) => isArabic ? nameAr : nameEn;

  factory FlowerStockEntity.fromMap(Map<String, dynamic> map) {
    final flower = map['flower_types'];
    final flowerMap = flower is List && flower.isNotEmpty && flower.first is Map
        ? Map<String, dynamic>.from(flower.first as Map)
        : flower is Map
        ? Map<String, dynamic>.from(flower)
        : <String, dynamic>{};
    return FlowerStockEntity(
      id: map['id'] as String? ?? '',
      nameAr: flowerMap['name_ar'] as String? ?? '',
      nameEn: flowerMap['name_en'] as String? ?? '',
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      reservedQuantity: (map['reserved_quantity'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [id, nameAr, nameEn, quantity, reservedQuantity];
}
