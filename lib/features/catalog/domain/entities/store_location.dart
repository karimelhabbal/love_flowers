import 'package:equatable/equatable.dart';

/// The physical shop a customer can visit.
///
/// This is the `branches` row that carries the storefront address, never a
/// computed value: if the owner clears a field in the dashboard the app shows
/// nothing rather than inventing copy.
class StoreLocation extends Equatable {
  const StoreLocation({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.city = '',
    this.address = '',
    this.addressEn = '',
    this.phone = '',
    this.mapUrl = '',
    this.openingHoursAr = '',
    this.openingHoursEn = '',
    this.imagePath = '',
    this.latitude,
    this.longitude,
  });

  factory StoreLocation.fromMap(Map<String, dynamic> map) {
    return StoreLocation(
      id: map['id'] as String? ?? '',
      nameAr: map['name_ar'] as String? ?? '',
      nameEn: map['name_en'] as String? ?? '',
      city: map['city'] as String? ?? '',
      address: map['address'] as String? ?? '',
      addressEn: map['address_en'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      mapUrl: map['map_url'] as String? ?? '',
      openingHoursAr: map['opening_hours_ar'] as String? ?? '',
      openingHoursEn: map['opening_hours_en'] as String? ?? '',
      imagePath: map['image_path'] as String? ?? '',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }

  final String id;
  final String nameAr;
  final String nameEn;
  final String city;
  final String address;
  final String addressEn;
  final String phone;
  final String mapUrl;
  final String openingHoursAr;
  final String openingHoursEn;
  final String imagePath;
  final double? latitude;
  final double? longitude;

  /// The columns every storefront read needs, shared by the customer and the
  /// owner data sources so both always see the same branch.
  static const columns =
      'id, name_ar, name_en, slug, city, address, address_en, phone, map_url, '
      'opening_hours_ar, opening_hours_en, latitude, longitude, is_default, image_path';

  /// Picks the row that represents the shop customers can walk into.
  ///
  /// The live project also holds a staging branch flagged `is_default`, and that
  /// flag drives checkout, so it is deliberately not the primary signal: the
  /// storefront is the branch that actually carries coordinates. `main` is the
  /// fallback for a database that has not been located yet.
  static StoreLocation? fromBranches(List<Map<String, dynamic>> rows) {
    final row = pickBranch(rows);
    return row == null ? null : StoreLocation.fromMap(row);
  }

  /// The winning row, for callers that still need the raw map.
  static Map<String, dynamic>? pickBranch(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) return null;
    final located = rows.where(
      (row) => row['latitude'] != null && row['longitude'] != null,
    );
    if (located.isNotEmpty) return located.first;
    final main = rows.where((row) => row['slug'] == 'main');
    if (main.isNotEmpty) return main.first;
    final fallback = rows.where((row) => row['is_default'] == true);
    if (fallback.isNotEmpty) return fallback.first;
    return rows.first;
  }

  bool get isEmpty => id.isEmpty;
  bool get hasCoordinates => latitude != null && longitude != null;
  bool get hasPhone => phone.trim().isNotEmpty;

  String name(bool isArabic) {
    final preferred = isArabic ? nameAr : nameEn;
    final fallback = isArabic ? nameEn : nameAr;
    return preferred.trim().isEmpty ? fallback : preferred;
  }

  String addressText(bool isArabic) {
    final preferred = isArabic ? address : addressEn;
    final fallback = isArabic ? addressEn : address;
    return preferred.trim().isEmpty ? fallback : preferred;
  }

  String hours(bool isArabic) {
    final preferred = isArabic ? openingHoursAr : openingHoursEn;
    final fallback = isArabic ? openingHoursEn : openingHoursAr;
    return preferred.trim().isEmpty ? fallback : preferred;
  }

  /// Digits only, so `tel:` accepts the stored formatting on every dialer.
  String get dialNumber => phone.replaceAll(RegExp(r'[^0-9+]'), '');

  /// Turn-by-turn directions. Built from the coordinates so it opens the
  /// device's maps app without any API key.
  Uri? get directionsUri => hasCoordinates
      ? Uri.parse(
          'https://www.google.com/maps/dir/?api=1'
          '&destination=$latitude,$longitude',
        )
      : placeUri;

  /// The shop's Google Maps place page, as saved by the owner.
  Uri? get placeUri {
    final trimmed = mapUrl.trim();
    if (trimmed.isNotEmpty) {
      final uri = Uri.tryParse(trimmed);
      if (uri != null && uri.hasScheme) return uri;
    }
    if (!hasCoordinates) return null;
    return Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
    );
  }

  Uri? get callUri => hasPhone ? Uri(scheme: 'tel', path: dialNumber) : null;

  /// WhatsApp on the same number the shop answers on.
  ///
  /// `wa.me` needs the international number without `+`, spaces or dashes, so
  /// the stored formatting is stripped. Returns null when no number is set,
  /// which lets the button stay disabled instead of opening a broken link.
  Uri? get whatsappUri {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return Uri.parse('https://wa.me/$digits');
  }

  /// Ready-to-send message for WhatsApp or any share target.
  String shareMessage(bool isArabic) {
    final lines = <String>[
      name(isArabic),
      if (addressText(isArabic).isNotEmpty) addressText(isArabic),
      if (hours(isArabic).isNotEmpty) hours(isArabic),
      // A leading LRM keeps "+20..." from being reordered by an RTL paragraph.
      if (hasPhone) '\u200E$phone',
      if (placeUri != null) placeUri.toString(),
    ];
    return lines.join('\n');
  }

  StoreLocation copyWith({
    String? nameAr,
    String? nameEn,
    String? city,
    String? address,
    String? addressEn,
    String? phone,
    String? mapUrl,
    String? openingHoursAr,
    String? openingHoursEn,
    double? latitude,
    double? longitude,
    String? imagePath,
  }) {
    return StoreLocation(
      id: id,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      city: city ?? this.city,
      address: address ?? this.address,
      addressEn: addressEn ?? this.addressEn,
      phone: phone ?? this.phone,
      mapUrl: mapUrl ?? this.mapUrl,
      openingHoursAr: openingHoursAr ?? this.openingHoursAr,
      openingHoursEn: openingHoursEn ?? this.openingHoursEn,
      imagePath: imagePath ?? this.imagePath,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  @override
  List<Object?> get props => [
    id,
    nameAr,
    nameEn,
    city,
    address,
    addressEn,
    phone,
    mapUrl,
    openingHoursAr,
    openingHoursEn,
    imagePath,
    latitude,
    longitude,
  ];
}
