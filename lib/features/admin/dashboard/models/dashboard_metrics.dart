import '../../../../models/order_model.dart';

/// Penjualan satu hari pada grafik mingguan.
class DailySales {
  const DailySales({
    required this.date,
    required this.orderCount,
    required this.revenue,
  });

  final DateTime date;
  final int orderCount;
  final int revenue;
}

/// Metrik dashboard admin yang dihitung dari data Firestore aktual.
///
/// - [totalRevenue] hanya menjumlahkan pesanan berstatus "Selesai".
/// - [totalOrders] menghitung seluruh pesanan yang tersimpan, apa pun statusnya.
/// - [weeklySales] berisi tujuh hari terakhir (termasuk hari ini) dan hanya
///   menghitung pesanan "Selesai", sehingga pendapatannya konsisten dengan
///   [totalRevenue]. Pesanan dengan `createdAt` tidak valid dilewati.
/// - [recentOrders] hanya berisi pesanan dengan `createdAt` valid, diurutkan
///   dari yang terbaru.
class DashboardMetrics {
  const DashboardMetrics({
    required this.totalRevenue,
    required this.totalOrders,
    required this.completedOrders,
    required this.weeklySales,
    required this.recentOrders,
  });

  final int totalRevenue;
  final int totalOrders;
  final int completedOrders;
  final List<DailySales> weeklySales;
  final List<OrderModel> recentOrders;

  static const int recentOrderLimit = 5;
  static const int weeklyDayCount = 7;

  static bool isCompleted(OrderModel order) {
    return order.status.trim().toLowerCase() == 'selesai';
  }

  factory DashboardMetrics.fromOrders(
    List<OrderModel> orders, {
    DateTime? now,
    int recentLimit = recentOrderLimit,
  }) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);

    var totalRevenue = 0;
    var completedOrders = 0;
    for (final order in orders) {
      if (isCompleted(order)) {
        completedOrders++;
        totalRevenue += order.totalPrice;
      }
    }

    // Inisialisasi tujuh hari terakhir agar hari tanpa pesanan tetap tampil 0.
    final dailyMap = <DateTime, DailySales>{};
    for (var i = weeklyDayCount - 1; i >= 0; i--) {
      final date = today.subtract(Duration(days: i));
      dailyMap[date] = DailySales(date: date, orderCount: 0, revenue: 0);
    }

    for (final order in orders) {
      // Hanya pesanan selesai yang dihitung sebagai penjualan/pendapatan,
      // sama seperti definisi totalRevenue di atas.
      if (!isCompleted(order) || !order.hasValidCreatedAt) continue;

      final createdAt = order.createdAt.toLocal();
      final day = DateTime(createdAt.year, createdAt.month, createdAt.day);
      final existing = dailyMap[day];
      if (existing == null) continue;

      dailyMap[day] = DailySales(
        date: day,
        orderCount: existing.orderCount + 1,
        revenue: existing.revenue + order.totalPrice,
      );
    }

    final weeklySales = dailyMap.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    // Tanggal tidak valid tidak bisa diurutkan dengan andal, jadi tidak
    // ditampilkan pada daftar pesanan terbaru.
    final recentOrders =
        orders.where((order) => order.hasValidCreatedAt).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return DashboardMetrics(
      totalRevenue: totalRevenue,
      totalOrders: orders.length,
      completedOrders: completedOrders,
      weeklySales: weeklySales,
      recentOrders: recentOrders.take(recentLimit).toList(),
    );
  }
}
