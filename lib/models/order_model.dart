import 'package:cloud_firestore/cloud_firestore.dart';

import 'order_item.dart';

class OrderModel {
  final String id;
  final String customerId;
  final String customerName;
  final List<OrderItem> items;
  final int totalPrice;
  final String paymentMethod;
  final String paymentStatus;
  final String status;
  final DateTime createdAt;

  /// `false` bila `createdAt` di Firestore null atau tidak dapat diparse.
  /// Dashboard memakai flag ini agar pesanan dengan tanggal tidak valid tidak
  /// masuk ke grafik mingguan maupun daftar pesanan terbaru.
  final bool hasValidCreatedAt;
  final DateTime? updatedAt;
  final String orderType;
  final bool useEcoPackaging;
  final String orderNote;

  const OrderModel({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.items,
    required this.totalPrice,
    required this.paymentMethod,
    this.paymentStatus = 'simulated',
    this.status = 'Diterima',
    required this.createdAt,
    this.hasValidCreatedAt = true,
    this.updatedAt,
    this.orderType = 'Pickup',
    this.useEcoPackaging = false,
    this.orderNote = '',
  });

  OrderModel copyWith({
    String? id,
    String? customerId,
    String? customerName,
    List<OrderItem>? items,
    int? totalPrice,
    String? paymentMethod,
    String? paymentStatus,
    String? status,
    DateTime? createdAt,
    bool? hasValidCreatedAt,
    DateTime? updatedAt,
    String? orderType,
    bool? useEcoPackaging,
    String? orderNote,
  }) {
    return OrderModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      items: items ?? this.items,
      totalPrice: totalPrice ?? this.totalPrice,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      hasValidCreatedAt: hasValidCreatedAt ?? this.hasValidCreatedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      orderType: orderType ?? this.orderType,
      useEcoPackaging: useEcoPackaging ?? this.useEcoPackaging,
      orderNote: orderNote ?? this.orderNote,
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'customerId': customerId,
      'customerName': customerName,
      'items': items.map((item) => item.toMap()).toList(),
      'totalPrice': totalPrice,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'status': status,
      'orderType': orderType,
      'useEcoPackaging': useEcoPackaging,
      'orderNote': orderNote,
      'createdAt': Timestamp.fromDate(createdAt),
    };

    if (updatedAt != null) {
      map['updatedAt'] = Timestamp.fromDate(updatedAt!);
    }

    return map;
  }

  factory OrderModel.fromMap(Map<String, dynamic> map, {required String id}) {
    DateTime? parseTimestamp(dynamic value) {
      if (value is Timestamp) {
        return value.toDate();
      } else if (value is String) {
        return DateTime.tryParse(value);
      } else if (value is int) {
        return DateTime.fromMillisecondsSinceEpoch(value);
      }
      return null;
    }

    DateTime? parseNullableTimestamp(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) {
        return value.toDate();
      } else if (value is String) {
        return DateTime.tryParse(value);
      } else if (value is int) {
        return DateTime.fromMillisecondsSinceEpoch(value);
      }
      return null;
    }

    final rawItems = map['items'] as List<dynamic>? ?? [];
    final items = rawItems
        .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final parsedCreatedAt = parseTimestamp(map['createdAt']);

    return OrderModel(
      id: id,
      customerId: map['customerId'] as String? ?? '',
      customerName: map['customerName'] as String? ?? 'Pelanggan',
      items: items,
      totalPrice: (map['totalPrice'] as num?)?.toInt() ?? 0,
      paymentMethod: map['paymentMethod'] as String? ?? 'QRIS',
      paymentStatus: map['paymentStatus'] as String? ?? 'simulated',
      status: map['status'] as String? ?? 'Diterima',
      createdAt: parsedCreatedAt ?? DateTime.now(),
      hasValidCreatedAt: parsedCreatedAt != null,
      updatedAt: parseNullableTimestamp(map['updatedAt']),
      orderType: map['orderType'] as String? ?? 'Pickup',
      useEcoPackaging: map['useEcoPackaging'] as bool? ?? false,
      orderNote: map['orderNote'] as String? ?? '',
    );
  }

  factory OrderModel.fromDocumentSnapshot(DocumentSnapshot doc) {
    return OrderModel.fromMap(
      (doc.data() as Map<String, dynamic>?) ?? {},
      id: doc.id,
    );
  }
}
