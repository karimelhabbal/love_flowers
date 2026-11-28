import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/features/orders/domain/entities/order.dart';

void main() {
  group('OrderStatus', () {
    test('parses backend values and falls back to pending', () {
      expect(
        OrderStatus.fromString('out_for_delivery'),
        OrderStatus.outForDelivery,
      );
      expect(OrderStatus.fromString('cancelled'), OrderStatus.cancelled);
      expect(OrderStatus.fromString(null), OrderStatus.pending);
      expect(OrderStatus.fromString('not-a-status'), OrderStatus.pending);
    });

    test('only allows the transitions enforced by the server', () {
      expect(OrderStatus.pending.allowedNextStatuses, [
        OrderStatus.confirmed,
        OrderStatus.cancelled,
      ]);
      expect(OrderStatus.confirmed.allowedNextStatuses, [
        OrderStatus.preparing,
        OrderStatus.cancelled,
      ]);
      expect(OrderStatus.preparing.allowedNextStatuses, [OrderStatus.ready]);
      expect(OrderStatus.ready.allowedNextStatuses, [
        OrderStatus.outForDelivery,
      ]);
      expect(OrderStatus.outForDelivery.allowedNextStatuses, [
        OrderStatus.delivered,
      ]);
      expect(OrderStatus.delivered.allowedNextStatuses, isEmpty);
      expect(OrderStatus.cancelled.allowedNextStatuses, isEmpty);
    });

    test('maps statuses to timeline steps', () {
      expect(OrderStatus.pending.stepIndex, 0);
      expect(OrderStatus.delivered.stepIndex, 5);
      expect(OrderStatus.cancelled.stepIndex, 0);
    });
  });

  group('OrderEntity.fromMap', () {
    final map = <String, dynamic>{
      'id': 'order-1',
      'customer_id': 'customer-1',
      'status': 'preparing',
      'subtotal_egp': 500,
      'delivery_fee_egp': 50,
      'discount_egp': 25,
      'total_egp': 525,
      'payment_method': 'cash_on_delivery',
      'payment_status': 'unpaid',
      'order_number': 'LF-1001',
      'recipient_name': 'Mona',
      'recipient_phone': '01000000000',
      'delivery_city': 'Cairo',
      'delivery_district': 'Zamalek',
      'delivery_street': 'Nile St',
      'delivery_building': '12',
      'delivery_floor': '3',
      'delivery_apartment': '5',
      'delivery_landmark': 'Blue door',
      'delivery_date': '2026-12-01',
      'delivery_time_slot': '18:00-20:00',
      'gift_message': 'Happy birthday',
      'gift_wrap': true,
      'customer_notes': 'Call on arrival',
      'created_at': '2026-11-28T10:00:00Z',
      'updated_at': '2026-11-28T11:00:00Z',
      'order_items': [
        {
          'id': 'item-1',
          'product_id': 'product-1',
          'product_name_ar': 'باقة ورد',
          'product_name_en': 'Rose bouquet',
          'variant_name_ar': 'كبيرة',
          'variant_name_en': 'Large',
          'image_urls': ['https://example.com/rose.jpg'],
          'quantity': 2,
          'unit_price_egp': 250,
          'line_total_egp': 500,
          'sku': 'ROSE-1',
          'gift_message': '',
          'gift_wrap': false,
          'order_item_options': [
            {'option_name_ar': 'تنسيق فاخر'},
          ],
          'order_item_flowers': [
            {'flower_name_ar': 'ورد أحمر', 'quantity': 12},
          ],
          'order_item_addons': [
            {'addon_name_ar': 'شوكولاتة', 'quantity': 1},
          ],
        },
      ],
      'order_status_history': [
        {
          'id': 'event-1',
          'new_status': 'confirmed',
          'note': 'Payment verified',
          'created_at': '2026-11-28T10:05:00Z',
        },
      ],
    };

    test('maps order columns and snapshots', () {
      final order = OrderEntity.fromMap(map);

      expect(order.id, 'order-1');
      expect(order.customerId, 'customer-1');
      expect(order.status, OrderStatus.preparing);
      expect(order.subtotal, 500);
      expect(order.deliveryFee, 50);
      expect(order.discount, 25);
      expect(order.total, 525);
      expect(order.orderNumber, 'LF-1001');
      expect(order.customerName, 'Mona');
      expect(order.customerPhone, '01000000000');
      expect(order.deliveryDate, '2026-12-01');
      expect(order.deliveryTimeSlot, '18:00-20:00');
      expect(order.deliveryInstructions, 'Call on arrival');
      expect(order.createdAt, DateTime.utc(2026, 11, 28, 10));
      expect(order.addressSnapshot['delivery_district'], 'Zamalek');
      expect(order.giftSnapshot['gift_message'], 'Happy birthday');
      expect(order.giftSnapshot['gift_wrap'], isTrue);
    });

    test('maps items, customization snapshots and status history', () {
      final order = OrderEntity.fromMap(map);
      final item = order.items.single;

      expect(item.productId, 'product-1');
      expect(item.productNameEn, 'Rose bouquet - Large');
      expect(item.quantity, 2);
      expect(item.lineTotal, 500);
      expect(item.computedLineTotal, 500);
      expect(item.imageUrl, 'https://example.com/rose.jpg');
      expect(item.customizationLines, [
        'تنسيق فاخر',
        'ورد أحمر × 12',
        'شوكولاتة × 1',
      ]);

      final event = order.events.single;
      expect(event.status, OrderStatus.confirmed);
      expect(event.note, 'Payment verified');
      expect(event.createdAt, DateTime.utc(2026, 11, 28, 10, 5));
    });

    test('tolerates missing optional columns', () {
      final order = OrderEntity.fromMap(const {'id': 'order-2'});

      expect(order.id, 'order-2');
      expect(order.status, OrderStatus.pending);
      expect(order.subtotal, 0);
      expect(order.total, 0);
      expect(order.items, isEmpty);
      expect(order.events, isEmpty);
      expect(order.createdAt, isNull);
    });
  });

  group('OrderItemEntity', () {
    test(
      'falls back to unit price times quantity when line total is absent',
      () {
        const item = OrderItemEntity(
          id: 'item-1',
          productId: 'product-1',
          productNameAr: 'باقة',
          productNameEn: 'Bouquet',
          quantity: 3,
          unitPrice: 100,
        );

        expect(item.computedLineTotal, 300);
      },
    );

    test('prefers the server line total when present', () {
      const item = OrderItemEntity(
        id: 'item-1',
        productId: 'product-1',
        productNameAr: 'باقة',
        productNameEn: 'Bouquet',
        quantity: 3,
        unitPrice: 100,
        lineTotal: 280,
      );

      expect(item.computedLineTotal, 280);
    });
  });
}
