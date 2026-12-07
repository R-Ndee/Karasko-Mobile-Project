import 'package:flutter/material.dart';

import '../../../../models/product.dart';

/// Model adapter sementara untuk kompatibilitas UI Admin yang lama.
///
/// CATATAN PENTING & BATASAN MODEL:
/// - `stock`: Hanya digunakan sebagai representasi kuantitas visual di UI lama.
///   Firestore Karasko menggunakan availability berbasis boolean (`isAvailable`),
///   bukan kuantitas stok integer.
/// - `icon`: Digunakan hanya untuk ikon visual Flutter lokal, tidak disimpan ke Firestore.
/// - Field Firestore seperti `id`, `sizeExtraPrices`, `imageUrl`, `isAvailable`, `createdAt`,
///   dan `updatedAt` dipertahankan dalam adapter ini agar data tidak hilang saat konversi
///   bolak-balik antara `Product` dan `AdminProduct`.
class AdminProduct {
  final String? id;
  final String name;
  final String category;
  final int price;
  final int stock;
  final String description;
  final IconData icon;
  final bool isAvailable;
  final String? imageUrl;
  final Map<String, int>? sizeExtraPrices;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static const Object _sentinel = Object();

  const AdminProduct({
    this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    this.description = '',
    required this.icon,
    this.isAvailable = true,
    this.imageUrl,
    this.sizeExtraPrices,
    this.createdAt,
    this.updatedAt,
  });

  /// Mengonversi `AdminProduct` ke model kanonikal `Product`.
  /// Mempertahankan metadata `id`, `sizeExtraPrices`, `imageUrl`, `isAvailable`,
  /// serta timestamp tanpa kehilangan data.
  Product toProduct({
    String? id,
    bool? isAvailable,
    String? imageUrl,
    Map<String, int>? sizeExtraPrices,
  }) {
    return Product(
      id: id ?? this.id ?? '',
      name: name,
      description: description,
      category: category,
      basePrice: price,
      sizeExtraPrices:
          sizeExtraPrices ??
          this.sizeExtraPrices ??
          Product.defaultSizeExtraPrices,
      imageUrl: imageUrl ?? this.imageUrl,
      isAvailable: isAvailable ?? this.isAvailable,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// Membuat `AdminProduct` dari model kanonikal `Product`.
  /// Seluruh data penting Firestore disimpan agar tidak terhapus saat diedit di UI.
  factory AdminProduct.fromProduct(
    Product product, {
    int stock = 0,
    IconData icon = Icons.coffee_rounded,
  }) {
    return AdminProduct(
      id: product.id,
      name: product.name,
      category: product.category,
      price: product.basePrice,
      stock: stock,
      description: product.description,
      icon: icon,
      isAvailable: product.isAvailable,
      imageUrl: product.imageUrl,
      sizeExtraPrices: product.sizeExtraPrices,
      createdAt: product.createdAt,
      updatedAt: product.updatedAt,
    );
  }

  AdminProduct copyWith({
    String? id,
    String? name,
    String? category,
    int? price,
    int? stock,
    String? description,
    IconData? icon,
    bool? isAvailable,
    Object? imageUrl = _sentinel,
    Map<String, int>? sizeExtraPrices,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AdminProduct(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      isAvailable: isAvailable ?? this.isAvailable,
      imageUrl: identical(imageUrl, _sentinel)
          ? this.imageUrl
          : imageUrl as String?,
      sizeExtraPrices: sizeExtraPrices ?? this.sizeExtraPrices,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
