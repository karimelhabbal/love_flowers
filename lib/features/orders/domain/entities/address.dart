import 'package:equatable/equatable.dart';

/// Active delivery zone from public.delivery_zones. Fees and minimums are
/// authoritative on the server and are validated again by checkout_cart.
class DeliveryZoneEntity extends Equatable {
  const DeliveryZoneEntity({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.fee,
    required this.minimumOrder,
    this.estimatedMinutes = 0,
    this.branchId = '',
    this.isActive = true,
    this.sortOrder = 0,
  });

  final String id;
  final String branchId;
  final String nameAr;
  final String nameEn;
  final double fee;
  final double minimumOrder;
  final int estimatedMinutes;
  final bool isActive;
  final int sortOrder;

  String name(bool isArabic) => isArabic ? nameAr : nameEn;

  factory DeliveryZoneEntity.fromMap(Map<String, dynamic> map) {
    return DeliveryZoneEntity(
      id: map['id'] as String? ?? '',
      nameAr: map['name_ar'] as String? ?? '',
      nameEn: map['name_en'] as String? ?? '',
      fee: (map['delivery_fee_egp'] as num?)?.toDouble() ?? 0,
      minimumOrder: (map['minimum_order_egp'] as num?)?.toDouble() ?? 0,
      estimatedMinutes:
          (map['estimated_delivery_minutes'] as num?)?.toInt() ?? 0,
      branchId: map['branch_id'] as String? ?? '',
      isActive: map['is_active'] as bool? ?? true,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props =>
      [
    id,
    nameAr,
    nameEn,
    fee,
    minimumOrder,
    estimatedMinutes,
    branchId,
    isActive,
    sortOrder,
  ];
}

class AddressEntity extends Equatable {
  const AddressEntity({
    required this.id,
    required this.label,
    required this.fullName,
    required this.phone,
    required this.city,
    required this.street,
    this.building = '',
    this.notes = '',
    this.isDefault = false,
    this.zoneId = '',
    this.district = '',
    this.apartment = '',
    this.floor = '',
  });

  final String id;
  final String label;
  final String fullName;
  final String phone;
  final String city;
  final String street;
  final String building;
  final String notes;
  final bool isDefault;
  final String zoneId;
  final String district;
  final String apartment;
  final String floor;

  String get displayLine => [
        street,
        building,
        district,
        city,
      ].where((element) => element.isNotEmpty).join('، ');

  factory AddressEntity.fromMap(Map<String, dynamic> map) {
    return AddressEntity(
      id: map['id'] as String? ?? '',
      label: map['label'] as String? ?? '',
      fullName: map['recipient_name'] as String? ?? '',
      phone: map['recipient_phone'] as String? ?? '',
      city: map['city'] as String? ?? '',
      street: map['street'] as String? ?? '',
      building: map['building'] as String? ?? '',
      notes: map['landmark'] as String? ?? '',
      isDefault: map['is_default'] as bool? ?? false,
      zoneId: map['zone_id'] as String? ?? '',
      district: map['district'] as String? ?? '',
      apartment: map['apartment'] as String? ?? '',
      floor: map['floor'] as String? ?? '',
    );
  }

  /// Column names verified against public.customer_addresses.
  Map<String, dynamic> toMap() => {
        'label': label,
        'recipient_name': fullName,
        'recipient_phone': phone,
        'city': city,
        'district': district,
        'street': street,
        'building': building,
        'apartment': apartment,
        'floor': floor,
        'landmark': notes,
        'zone_id': zoneId.isEmpty ? null : zoneId,
        'is_default': isDefault,
      };

  @override
  List<Object?> get props => [
        id,
        label,
        fullName,
        phone,
        city,
        street,
        building,
        notes,
        isDefault,
        zoneId,
        district,
        apartment,
        floor,
      ];
}
