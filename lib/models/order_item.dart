import 'cart_item.dart';

class OrderItem {
  final String productId;
  final String productName;
  final int quantity;
  final String size;
  final int sizeVolumeMl;
  final int sizeExtraPrice;
  final int unitPrice;
  final String temperature;
  final String sugarLevel;
  final String iceLevel;
  final int subtotal;

  const OrderItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.size,
    required this.sizeVolumeMl,
    required this.sizeExtraPrice,
    required this.unitPrice,
    required this.temperature,
    required this.sugarLevel,
    required this.iceLevel,
    required this.subtotal,
  });

  /// Helper akses cepat untuk nama produk pada widget
  String get name => productName;

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'quantity': quantity,
      'size': size,
      'sizeVolumeMl': sizeVolumeMl,
      'sizeExtraPrice': sizeExtraPrice,
      'unitPrice': unitPrice,
      'temperature': temperature,
      'sugarLevel': sugarLevel,
      'iceLevel': iceLevel,
      'subtotal': subtotal,
    };
  }

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    final quantity = (map['quantity'] as num?)?.toInt() ?? 1;
    final unitPrice = (map['unitPrice'] as num?)?.toInt() ?? 0;
    final subtotal =
        (map['subtotal'] as num?)?.toInt() ?? (unitPrice * quantity);

    return OrderItem(
      productId: map['productId'] as String? ?? '',
      productName:
          map['productName'] as String? ?? map['name'] as String? ?? '',
      quantity: quantity,
      size: map['size'] as String? ?? 'Regular',
      sizeVolumeMl: (map['sizeVolumeMl'] as num?)?.toInt() ?? 350,
      sizeExtraPrice: (map['sizeExtraPrice'] as num?)?.toInt() ?? 0,
      unitPrice: unitPrice,
      temperature: map['temperature'] as String? ?? 'Iced',
      sugarLevel: map['sugarLevel'] as String? ?? 'Less Sugar',
      iceLevel: map['iceLevel'] as String? ?? 'Normal Ice',
      subtotal: subtotal,
    );
  }

  factory OrderItem.fromCartItem(
    CartItem cartItem, {
    int? recalculatedUnitPrice,
    int? recalculatedExtraPrice,
    String? currentProductName,
  }) {
    final effectiveExtraPrice =
        recalculatedExtraPrice ?? cartItem.sizeExtraPrice;
    final effectiveUnitPrice = recalculatedUnitPrice ?? cartItem.unitPrice;
    final effectiveSubtotal = effectiveUnitPrice * cartItem.quantity;

    return OrderItem(
      productId: cartItem.product.id,
      productName: currentProductName ?? cartItem.product.name,
      quantity: cartItem.quantity,
      size: cartItem.size,
      sizeVolumeMl: cartItem.sizeVolumeMl,
      sizeExtraPrice: effectiveExtraPrice,
      unitPrice: effectiveUnitPrice,
      temperature: cartItem.temperature,
      sugarLevel: cartItem.sugarLevel,
      iceLevel: cartItem.iceLevel,
      subtotal: effectiveSubtotal,
    );
  }
}
