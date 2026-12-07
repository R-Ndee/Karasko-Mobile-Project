import 'package:flutter_test/flutter_test.dart';
import 'package:karasko_mobile_project/features/admin/dashboard/models/dashboard_metrics.dart';
import 'package:karasko_mobile_project/models/order_model.dart';

OrderModel _order({
  required String id,
  required String status,
  required int totalPrice,
  required DateTime createdAt,
  bool hasValidCreatedAt = true,
}) {
  return OrderModel(
    id: id,
    customerId: 'customer-1',
    customerName: 'Pelanggan',
    items: const [],
    totalPrice: totalPrice,
    paymentMethod: 'QRIS',
    status: status,
    createdAt: createdAt,
    hasValidCreatedAt: hasValidCreatedAt,
  );
}

void main() {
  final now = DateTime(2026, 12, 4, 12);

  test('total revenue only counts completed orders', () {
    final metrics = DashboardMetrics.fromOrders([
      _order(id: 'a', status: 'Selesai', totalPrice: 10000, createdAt: now),
      _order(id: 'b', status: 'Diterima', totalPrice: 5000, createdAt: now),
      _order(id: 'c', status: 'Selesai', totalPrice: 20000, createdAt: now),
    ], now: now);

    expect(metrics.totalRevenue, 30000);
    expect(metrics.completedOrders, 2);
  });

  test('weekly sales only counts completed orders in the last seven days', () {
    final metrics = DashboardMetrics.fromOrders([
      _order(
        id: 'today-completed',
        status: 'Selesai',
        totalPrice: 10000,
        createdAt: now,
      ),
      _order(
        id: 'yesterday-completed',
        status: 'selesai',
        totalPrice: 5000,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      _order(
        id: 'today-pending',
        status: 'Diterima',
        totalPrice: 7000,
        createdAt: now,
      ),
      _order(
        id: 'old-completed',
        status: 'Selesai',
        totalPrice: 9000,
        createdAt: now.subtract(const Duration(days: 10)),
      ),
    ], now: now);

    expect(metrics.weeklySales.length, 7);
    expect(
      metrics.weeklySales.fold<int>(0, (sum, day) => sum + day.revenue),
      15000,
    );
    expect(
      metrics.weeklySales.fold<int>(0, (sum, day) => sum + day.orderCount),
      2,
    );
    expect(metrics.weeklySales.last.revenue, 10000);
    expect(metrics.weeklySales[5].revenue, 5000);
  });

  test('total orders counts every status', () {
    final metrics = DashboardMetrics.fromOrders([
      _order(id: 'a', status: 'Diterima', totalPrice: 1, createdAt: now),
      _order(id: 'b', status: 'Disiapkan', totalPrice: 1, createdAt: now),
      _order(id: 'c', status: 'Siap Ambil', totalPrice: 1, createdAt: now),
      _order(id: 'd', status: 'Dibatalkan', totalPrice: 1, createdAt: now),
      _order(id: 'e', status: 'Selesai', totalPrice: 1, createdAt: now),
    ], now: now);

    expect(metrics.totalOrders, 5);
  });

  test('recent orders are the five newest by createdAt', () {
    final orders = List.generate(7, (index) {
      return _order(
        id: 'order-$index',
        status: 'Diterima',
        totalPrice: index,
        createdAt: now.subtract(Duration(days: index)),
      );
    });

    final metrics = DashboardMetrics.fromOrders(orders, now: now);

    expect(metrics.recentOrders.length, 5);
    expect(metrics.recentOrders.first.id, 'order-0');
    expect(metrics.recentOrders.last.id, 'order-4');
    for (var i = 1; i < metrics.recentOrders.length; i++) {
      expect(
        metrics.recentOrders[i - 1].createdAt.isAfter(
          metrics.recentOrders[i].createdAt,
        ),
        isTrue,
      );
    }
  });

  test('empty data produces zero metrics and seven empty days', () {
    final metrics = DashboardMetrics.fromOrders(const [], now: now);

    expect(metrics.totalRevenue, 0);
    expect(metrics.totalOrders, 0);
    expect(metrics.completedOrders, 0);
    expect(metrics.weeklySales.length, 7);
    expect(metrics.weeklySales.every((day) => day.revenue == 0), isTrue);
    expect(metrics.recentOrders, isEmpty);
  });

  test('invalid timestamps are excluded from weekly and recent data', () {
    final metrics = DashboardMetrics.fromOrders([
      _order(
        id: 'invalid-completed',
        status: 'Selesai',
        totalPrice: 12000,
        createdAt: now,
        hasValidCreatedAt: false,
      ),
      _order(
        id: 'valid-completed',
        status: 'Selesai',
        totalPrice: 8000,
        createdAt: now,
      ),
    ], now: now);

    // Pendapatan total tetap dihitung dari status, bukan timestamp.
    expect(metrics.totalRevenue, 20000);
    expect(metrics.totalOrders, 2);
    expect(
      metrics.weeklySales.fold<int>(0, (sum, day) => sum + day.revenue),
      8000,
    );
    expect(metrics.recentOrders.map((order) => order.id), ['valid-completed']);
  });

  test('OrderModel marks missing or invalid createdAt as invalid', () {
    final missing = OrderModel.fromMap(const {}, id: 'missing');
    final invalid = OrderModel.fromMap(const {
      'createdAt': 'bukan-tanggal',
    }, id: 'invalid');

    expect(missing.hasValidCreatedAt, isFalse);
    expect(invalid.hasValidCreatedAt, isFalse);
  });
}
