import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/features/catalog/domain/entities/product.dart';

void main() {
  group('ProductEntity admin cost fields', () {
    test('parses cost, barcode and freshness from the products row', () {
      final product = ProductEntity.fromMap(const {
        'id': 'p1',
        'name_ar': 'باقة',
        'name_en': 'Bouquet',
        'price_egp': 1500,
        'cost_egp': 900,
        'barcode': 'LF-001',
        'freshness_days': 7,
      });

      expect(product.costEgp, 900);
      expect(product.barcode, 'LF-001');
      expect(product.freshnessDays, 7);
      expect(product.marginPercent, closeTo(40, 0.001));
    });

    test('writes the new columns and omits an empty barcode', () {
      const product = ProductEntity(
        id: 'p1',
        categoryId: 'c1',
        nameAr: 'باقة',
        nameEn: 'Bouquet',
        price: 1200,
        costEgp: 700,
        barcode: '  ',
        freshnessDays: 5,
      );

      final map = product.toMap();

      expect(map['cost_egp'], 700);
      expect(map['barcode'], isNull);
      expect(map['freshness_days'], 5);
    });

    test('margin is unavailable without a cost', () {
      const product = ProductEntity(
        id: 'p1',
        categoryId: 'c1',
        nameAr: 'باقة',
        nameEn: 'Bouquet',
        price: 1200,
      );

      expect(product.marginPercent, isNull);
    });
  });
}
