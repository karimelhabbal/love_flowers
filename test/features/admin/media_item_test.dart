import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/admin/domain/entities/media_item.dart';

void main() {
  test('resolves localized owner names', () {
    const item = MediaItem(
      id: 'image-1',
      ownerId: 'product-1',
      type: MediaOwnerType.product,
      ownerNameAr: 'باقة',
      ownerNameEn: 'Bouquet',
      storagePath: 'products/a.png',
      isPrimary: true,
    );

    expect(item.ownerName(true), 'باقة');
    expect(item.ownerName(false), 'Bouquet');
    expect(item.isSingleOwner, false);
  });

  test('single-owner images are categories and flowers', () {
    const category = MediaItem(
      id: 'c1',
      ownerId: 'c1',
      type: MediaOwnerType.category,
      ownerNameAr: 'قسم',
      ownerNameEn: 'Category',
      storagePath: 'categories/a.png',
    );
    const flower = MediaItem(
      id: 'f1',
      ownerId: 'f1',
      type: MediaOwnerType.flowerType,
      ownerNameAr: 'وردة',
      ownerNameEn: 'Rose',
      storagePath: 'flowers/a.png',
    );

    expect(category.isSingleOwner, true);
    expect(flower.isSingleOwner, true);
  });
}
