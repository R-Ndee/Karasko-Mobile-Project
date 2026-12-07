import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karasko_mobile_project/models/order_item.dart';
import 'package:karasko_mobile_project/models/order_model.dart';

void main() {
  group('OrderItem Model Tests', () {
    test('creates OrderItem and converts to/from Map correctly', () {
      const item = OrderItem(
        productId: 'prod_1',
        productName: 'Kopi Susu Karasko',
        quantity: 2,
        size: 'Medium',
        sizeVolumeMl: 350,
        sizeExtraPrice: 4000,
        unitPrice: 24000,
        temperature: 'Iced',
        sugarLevel: 'Less Sugar',
        iceLevel: 'Normal Ice',
        subtotal: 48000,
      );

      final map = item.toMap();
      expect(map['productId'], 'prod_1');
      expect(map['productName'], 'Kopi Susu Karasko');
      expect(map['quantity'], 2);
      expect(map['unitPrice'], 24000);
      expect(map['subtotal'], 48000);

      final fromMapItem = OrderItem.fromMap(map);
      expect(fromMapItem.productId, 'prod_1');
      expect(fromMapItem.productName, 'Kopi Susu Karasko');
      expect(fromMapItem.name, 'Kopi Susu Karasko');
      expect(fromMapItem.quantity, 2);
      expect(fromMapItem.subtotal, 48000);
    });
  });

  group('OrderModel Tests', () {
    test('creates OrderModel and serializes with Firestore timestamps', () {
      final now = DateTime(2026, 11, 26, 12, 0);
      final item = const OrderItem(
        productId: 'prod_1',
        productName: 'Americano',
        quantity: 1,
        size: 'Regular',
        sizeVolumeMl: 250,
        sizeExtraPrice: 0,
        unitPrice: 20000,
        temperature: 'Hot',
        sugarLevel: 'No Sugar',
        iceLevel: 'No Ice',
        subtotal: 20000,
      );

      final order = OrderModel(
        id: 'order_123',
        customerId: 'user_abc',
        customerName: 'Budi Santoso',
        items: [item],
        totalPrice: 20000,
        paymentMethod: 'QRIS',
        paymentStatus: 'simulated',
        status: 'Diterima',
        createdAt: now,
        orderType: 'Pickup',
        useEcoPackaging: true,
        orderNote: 'Tanpa sedotan',
      );

      final map = order.toMap();
      expect(map['customerId'], 'user_abc');
      expect(map['customerName'], 'Budi Santoso');
      expect(map['totalPrice'], 20000);
      expect(map['status'], 'Diterima');
      expect(map['paymentStatus'], 'simulated');
      expect(map['createdAt'], isA<Timestamp>());

      final deserialized = OrderModel.fromMap(map, id: 'order_123');
      expect(deserialized.id, 'order_123');
      expect(deserialized.customerName, 'Budi Santoso');
      expect(deserialized.items.length, 1);
      expect(deserialized.items.first.productName, 'Americano');
      expect(deserialized.status, 'Diterima');
      expect(deserialized.useEcoPackaging, isTrue);
      expect(deserialized.orderNote, 'Tanpa sedotan');
    });

    test('OrderModel copyWith updates status and properties properly', () {
      final now = DateTime.now();
      final order = OrderModel(
        id: 'order_1',
        customerId: 'user_1',
        customerName: 'Alice',
        items: const [],
        totalPrice: 50000,
        paymentMethod: 'Tunai',
        status: 'Diterima',
        createdAt: now,
      );

      final updated = order.copyWith(status: 'Disiapkan');
      expect(updated.status, 'Disiapkan');
      expect(updated.customerId, 'user_1');
      expect(updated.customerName, 'Alice');
      expect(updated.totalPrice, 50000);
    });
  });
}
