import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/features/catalog/domain/entities/store_location.dart';

Map<String, dynamic> _row({
  required String id,
  required String slug,
  bool isDefault = false,
  double? latitude,
  double? longitude,
}) {
  return <String, dynamic>{
    'id': id,
    'slug': slug,
    'name_ar': 'زهور الحب',
    'name_en': 'Love Flowers',
    'city': 'المنزلة',
    'address': 'شارع العاشر من رمضان',
    'address_en': '10th of Ramadan Street',
    'phone': '+201066190642',
    'map_url': '',
    'opening_hours_ar': '',
    'opening_hours_en': '',
    'latitude': latitude,
    'longitude': longitude,
    'is_default': isDefault,
  };
}

void main() {
  group('branch selection', () {
    test('prefers the branch that carries coordinates', () {
      final picked = StoreLocation.pickBranch([
        _row(id: 'staging', slug: 'staging-main', isDefault: true),
        _row(
          id: 'main',
          slug: 'main',
          latitude: 31.1592506,
          longitude: 31.9308495,
        ),
      ]);

      // The staging branch is is_default because checkout uses it; the shop the
      // customer visits is the located one.
      expect(picked?['id'], 'main');
    });

    test('falls back to slug main, then is_default, then the first row', () {
      expect(
        StoreLocation.pickBranch([
          _row(id: 'staging', slug: 'staging-main', isDefault: true),
          _row(id: 'main', slug: 'main'),
        ])?['id'],
        'main',
      );
      expect(
        StoreLocation.pickBranch([
          _row(id: 'staging', slug: 'staging-main', isDefault: true),
          _row(id: 'other', slug: 'other'),
        ])?['id'],
        'staging',
      );
      expect(
        StoreLocation.pickBranch([_row(id: 'only', slug: 'only')])?['id'],
        'only',
      );
      expect(StoreLocation.pickBranch(const []), isNull);
    });
  });

  group('links', () {
    const location = StoreLocation(
      id: 'bdcab566',
      nameAr: 'زهور الحب',
      nameEn: 'Love Flowers',
      address: 'شارع العاشر من رمضان، المنزلة',
      addressEn: '10th of Ramadan Street, El Manzala',
      phone: '+20 106 619 0642',
      latitude: 31.1592506,
      longitude: 31.9308495,
    );

    test('directions point at the coordinates', () {
      expect(
        location.directionsUri.toString(),
        'https://www.google.com/maps/dir/?api=1'
        '&destination=31.1592506,31.9308495',
      );
    });

    test('dial link keeps only digits and the plus sign', () {
      expect(location.callUri.toString(), 'tel:+201066190642');
    });

    test('WhatsApp link uses the same number without formatting', () {
      expect(location.whatsappUri.toString(), 'https://wa.me/201066190642');
    });

    test('a saved place link wins over the coordinate search', () {
      final withMap = location.copyWith(
        mapUrl: 'https://www.google.com/maps/place/xyz',
      );
      expect(withMap.placeUri.toString(), 'https://www.google.com/maps/place/xyz');
    });

    test('no coordinates means no directions link', () {
      const withoutPlace = StoreLocation(
        id: 'x',
        nameAr: 'زهور الحب',
        nameEn: 'Love Flowers',
      );
      expect(withoutPlace.directionsUri, isNull);
      expect(withoutPlace.placeUri, isNull);
      expect(withoutPlace.callUri, isNull);
    });
  });

  group('copy', () {
    test('falls back to the other language instead of showing nothing', () {
      const location = StoreLocation(
        id: 'x',
        nameAr: 'زهور الحب',
        nameEn: 'Love Flowers',
        address: 'شارع العاشر من رمضان',
      );
      expect(location.addressText(true), 'شارع العاشر من رمضان');
      expect(location.addressText(false), 'شارع العاشر من رمضان');
      expect(location.hours(false), '');
    });

    test('share message carries the shop, phone and map link', () {
      const location = StoreLocation(
        id: 'x',
        nameAr: 'زهور الحب',
        nameEn: 'Love Flowers',
        address: 'شارع العاشر من رمضان',
        phone: '+201066190642',
        latitude: 31.1592506,
        longitude: 31.9308495,
      );
      final message = location.shareMessage(true);
      expect(message, contains('زهور الحب'));
      expect(message, contains('شارع العاشر من رمضان'));
      expect(message, contains('+201066190642'));
      expect(message, contains('maps'));
    });
  });
}
