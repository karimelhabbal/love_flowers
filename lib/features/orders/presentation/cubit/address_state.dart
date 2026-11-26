import 'package:equatable/equatable.dart';

import '../../domain/entities/address.dart';

enum AddressStatus { initial, loading, ready, failure }

class AddressState extends Equatable {
  const AddressState({
    this.status = AddressStatus.initial,
    this.addresses = const [],
    this.zones = const [],
    this.message,
  });

  final AddressStatus status;
  final List<AddressEntity> addresses;
  final List<DeliveryZoneEntity> zones;
  final String? message;

  AddressEntity? get defaultAddress {
    for (final address in addresses) {
      if (address.isDefault) return address;
    }
    return addresses.isEmpty ? null : addresses.first;
  }

  DeliveryZoneEntity? zoneFor(String zoneId) {
    if (zoneId.isEmpty) return null;
    for (final zone in zones) {
      if (zone.id == zoneId) return zone;
    }
    return null;
  }

  /// Zero means "unknown", never a claim that delivery is free.
  double feeFor(String zoneId) => zoneFor(zoneId)?.fee ?? 0;
  bool isZoneSupported(String zoneId) => zoneFor(zoneId) != null;

  AddressState copyWith({
    AddressStatus? status,
    List<AddressEntity>? addresses,
    List<DeliveryZoneEntity>? zones,
    String? message,
    bool clearMessage = false,
  }) {
    return AddressState(
      status: status ?? this.status,
      addresses: addresses ?? this.addresses,
      zones: zones ?? this.zones,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [status, addresses, zones, message];
}
