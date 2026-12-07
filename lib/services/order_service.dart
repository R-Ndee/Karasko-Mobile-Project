import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/cart_item.dart';
import '../models/order_item.dart';
import '../models/order_model.dart';
import '../models/product.dart';

class OrderService {
  final FirebaseFirestore _firestore;

  OrderService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _ordersCollection =>
      _firestore.collection('orders');

  CollectionReference<Map<String, dynamic>> get _productsCollection =>
      _firestore.collection('products');

  /// Membuat pesanan baru ke Firestore menggunakan Firestore Transaction.
  /// Membaca ulang setiap produk di keranjang belanja secara langsung dari Firestore,
  /// memvalidasi status ketersediaan, menghitung ulang harga per ukuran, dan
  /// menghitung total transaksi sebelum menulis pesanan.
  Future<OrderModel> createOrder({
    required String customerId,
    required String customerName,
    required List<CartItem> cartItems,
    required String paymentMethod,
    required String orderType,
    required bool useEcoPackaging,
    required String orderNote,
  }) async {
    if (cartItems.isEmpty) {
      throw Exception(
        'Keranjang belanja kosong. Tidak ada pesanan untuk diproses.',
      );
    }

    final newOrderDoc = _ordersCollection.doc();
    final orderId = newOrderDoc.id;

    final uniqueProductIds = cartItems.map((item) => item.product.id).toSet();
    final productDocRefs = {
      for (final id in uniqueProductIds) id: _productsCollection.doc(id),
    };

    final createdOrder = await _firestore.runTransaction<OrderModel>((
      transaction,
    ) async {
      // 1. TAHAP READ: Semua operasi baca harus selesai sebelum operasi tulis dalam transaction
      final productSnapshots =
          <String, DocumentSnapshot<Map<String, dynamic>>>{};
      for (final entry in productDocRefs.entries) {
        final doc = await transaction.get(entry.value);
        productSnapshots[entry.key] = doc;
      }

      // Validasi keberadaan dan ketersediaan setiap produk
      for (final item in cartItems) {
        final doc = productSnapshots[item.product.id];
        if (doc == null || !doc.exists || doc.data() == null) {
          throw Exception(
            'Produk "${item.product.name}" tidak ditemukan di database.',
          );
        }

        final data = doc.data()!;
        final isAvailable = data['isAvailable'] as bool? ?? false;
        if (!isAvailable) {
          final realName = data['name'] as String? ?? item.product.name;
          throw Exception('Produk "$realName" saat ini sedang tidak tersedia.');
        }
      }

      // 2. TAHAP REKALKULASI: Hitung ulang harga berdasarkan data Firestore aktual
      int calculatedTotalPrice = 0;
      final List<OrderItem> orderItems = [];

      for (final item in cartItems) {
        final data = productSnapshots[item.product.id]!.data()!;
        final realName = data['name'] as String? ?? item.product.name;

        // Gunakan normalisasi skema yang sama dengan Product.fromMap agar
        // harga Regular/Large konsisten (termasuk migrasi produk lama).
        final normalized = Product.normalizePricing(
          rawBasePrice: data['basePrice'] ?? data['price'],
          rawExtra: data['sizeExtraPrices'],
        );
        final basePrice = normalized.basePrice;
        final sizeExtraPrices = normalized.sizeExtraPrices;

        final normalizedSize = item.size.toLowerCase();
        // Validasi ukuran baru: hanya Regular dan Large yang diterima.
        if (!Product.defaultSizeExtraPrices.containsKey(normalizedSize)) {
          throw Exception(
            'Ukuran "${item.size}" tidak valid. Hanya Regular dan Large yang didukung.',
          );
        }
        final extraPrice = sizeExtraPrices[normalizedSize] ?? 0;
        final unitPrice = basePrice + extraPrice;
        final subtotal = unitPrice * item.quantity;
        calculatedTotalPrice += subtotal;

        orderItems.add(
          OrderItem(
            productId: item.product.id,
            productName: realName,
            quantity: item.quantity,
            size: item.size,
            sizeVolumeMl: item.sizeVolumeMl,
            sizeExtraPrice: extraPrice,
            unitPrice: unitPrice,
            temperature: item.temperature,
            sugarLevel: item.sugarLevel,
            iceLevel: item.iceLevel,
            subtotal: subtotal,
          ),
        );
      }

      // 3. TAHAP WRITE: Simpan order dokumen ke Firestore
      final now = DateTime.now();
      final effectiveCustomerName = customerName.trim().isNotEmpty
          ? customerName.trim()
          : 'Pelanggan';

      final orderData = <String, dynamic>{
        'customerId': customerId,
        'customerName': effectiveCustomerName,
        'items': orderItems.map((e) => e.toMap()).toList(),
        'totalPrice': calculatedTotalPrice,
        'paymentMethod': paymentMethod,
        'paymentStatus': 'simulated',
        'status': 'Diterima',
        'orderType': orderType,
        'useEcoPackaging': useEcoPackaging,
        'orderNote': orderNote.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      };

      transaction.set(newOrderDoc, orderData);

      return OrderModel(
        id: orderId,
        customerId: customerId,
        customerName: effectiveCustomerName,
        items: orderItems,
        totalPrice: calculatedTotalPrice,
        paymentMethod: paymentMethod,
        paymentStatus: 'simulated',
        status: 'Diterima',
        createdAt: now,
        orderType: orderType,
        useEcoPackaging: useEcoPackaging,
        orderNote: orderNote.trim(),
      );
    });

    return createdOrder;
  }

  /// Stream seluruh pesanan untuk admin.
  /// Pesanan diurutkan ascending (terlama ke terbaru) dalam memori Dart,
  /// sehingga pemanggilan `.reversed` pada UI admin akan menampilkan pesanan terbaru di paling atas.
  Stream<List<OrderModel>> getOrdersStream() {
    return _ordersCollection.snapshots().map((snapshot) {
      final orders = snapshot.docs
          .map((doc) => OrderModel.fromDocumentSnapshot(doc))
          .toList();
      orders.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return orders;
    });
  }

  /// Stream pesanan milik customer berdasarkan UID.
  /// Hanya mengambil dokumen yang sesuai dengan customerId.
  Stream<List<OrderModel>> getCustomerOrdersStream(String customerId) {
    return _ordersCollection
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snapshot) {
          final orders = snapshot.docs
              .map((doc) => OrderModel.fromDocumentSnapshot(doc))
              .toList();
          orders.sort((a, b) => a.createdAt.compareTo(b.createdAt));
          return orders;
        });
  }

  /// Mengambil detail pesanan tunggal berdasarkan ID.
  Future<OrderModel?> getOrderById(String orderId) async {
    final doc = await _ordersCollection.doc(orderId).get();
    if (!doc.exists || doc.data() == null) return null;
    return OrderModel.fromDocumentSnapshot(doc);
  }

  /// Memperbarui status pesanan (khusus admin).
  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    await _ordersCollection.doc(orderId).update({
      'status': newStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
