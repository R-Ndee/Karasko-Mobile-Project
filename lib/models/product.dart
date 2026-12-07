import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  final String id;
  final String name;
  final String description;
  final String category;
  final int basePrice;
  final Map<String, int> sizeExtraPrices;
  final String? imageUrl;
  final String? imagePath;
  final bool isAvailable;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static const Object _sentinel = Object();

  // Hanya dua ukuran yang didukung Karasko: Regular dan Large.
  // Regular tidak memiliki tambahan harga (0), Large menambah 4000
  // (selisih harga akhir Large lama terhadap Medium lama).
  static const Map<String, int> defaultSizeExtraPrices = {
    'regular': 0,
    'large': 4000,
  };

  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    int? basePrice,
    int? price,
    this.sizeExtraPrices = defaultSizeExtraPrices,
    this.imageUrl,
    this.imagePath,
    this.isAvailable = true,
    this.createdAt,
    this.updatedAt,
  }) : basePrice = basePrice ?? price ?? 0;

  /// Backward-compatibility getter for existing code calling `product.price`
  int get price => basePrice;

  /// Helper untuk mengambil tambahan harga berdasarkan ukuran (case-insensitive)
  int getExtraPriceForSize(String size) {
    return sizeExtraPrices[size.toLowerCase()] ?? 0;
  }

  /// Normalisasi harga produk dari data mentah Firestore ke skema baru
  /// (Regular/Large) tanpa mengubah dokumen sumber.
  ///
  /// Deteksi skema baru berdasarkan keberadaan key `regular` (skema lama
  /// memakai `small`/`medium`/`large`). Untuk dokumen lama:
  ///   Regular (harga akhir) = basePrice lama + medium extra lama
  ///   Large extra baru = large extra lama - medium extra lama
  /// sehingga harga akhir Large tetap sama dengan sebelumnya.
  ///
  /// Hasil hanya membawa key `regular` dan `large`.
  static ({int basePrice, Map<String, int> sizeExtraPrices}) normalizePricing({
    dynamic rawBasePrice,
    dynamic rawExtra,
  }) {
    int readInt(Map raw, String key, int fallback) {
      final v = raw[key] ?? raw[key[0].toUpperCase() + key.substring(1)];
      return v is num ? v.toInt() : fallback;
    }

    final effectiveBasePriceStart = rawBasePrice is num
        ? rawBasePrice.toInt()
        : 0;

    // Deteksi skema baru: keberadaan key `regular`.
    bool hasNewSchema = false;
    if (rawExtra is Map) {
      for (final key in rawExtra.keys) {
        if (key.toString().toLowerCase() == 'regular') {
          hasNewSchema = true;
          break;
        }
      }
    }

    final parsedExtraPrices = Map<String, int>.from(defaultSizeExtraPrices);

    if (rawExtra is Map) {
      rawExtra.forEach((key, val) {
        if (val is num) {
          final normalized = key.toString().toLowerCase();
          if (normalized == 'regular' || normalized == 'large') {
            parsedExtraPrices[normalized] = val.toInt();
          }
        }
      });
    }

    int effectiveBasePrice = effectiveBasePriceStart;

    if (!hasNewSchema && rawExtra is Map) {
      final oldMedium = readInt(rawExtra, 'medium', 4000);
      final oldLarge = readInt(rawExtra, 'large', 8000);

      effectiveBasePrice = effectiveBasePrice + oldMedium;
      parsedExtraPrices['regular'] = 0;
      parsedExtraPrices['large'] = oldLarge - oldMedium;
    }

    for (final entry in defaultSizeExtraPrices.entries) {
      parsedExtraPrices.putIfAbsent(entry.key, () => entry.value);
    }

    final cleaned = <String, int>{
      'regular':
          parsedExtraPrices['regular'] ?? defaultSizeExtraPrices['regular']!,
      'large': parsedExtraPrices['large'] ?? defaultSizeExtraPrices['large']!,
    };

    return (basePrice: effectiveBasePrice, sizeExtraPrices: cleaned);
  }

  /// Menghasilkan copy objek dengan perubahan nilai tertentu.
  /// Mendukung nullable `imageUrl`:
  /// - `copyWith(imageUrl: null)` akan mengosongkan gambar.
  /// - `copyWith(imageUrl: 'https://...')` akan mengubah gambar.
  /// - `copyWith()` tanpa menyertakan `imageUrl` akan mempertahankan nilai lama.
  Product copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    int? basePrice,
    int? price,
    Map<String, int>? sizeExtraPrices,
    Object? imageUrl = _sentinel,
    Object? imagePath = _sentinel,
    bool? isAvailable,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      basePrice: basePrice ?? price ?? this.basePrice,
      sizeExtraPrices: sizeExtraPrices ?? this.sizeExtraPrices,
      imageUrl: identical(imageUrl, _sentinel)
          ? this.imageUrl
          : imageUrl as String?,
      imagePath: identical(imagePath, _sentinel)
          ? this.imagePath
          : imagePath as String?,
      isAvailable: isAvailable ?? this.isAvailable,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Serialisasi data produk murni (tanpa FieldValue.serverTimestamp).
  /// Penentuan server timestamp merupakan tanggung jawab service database.
  /// Hanya key `regular` dan `large` yang diserialisasi; key legacy
  /// (`small`, `medium`) tidak ikut tersimpan.
  Map<String, dynamic> toMap() {
    final cleanSizeExtraPrices = <String, int>{
      'regular':
          sizeExtraPrices['regular'] ?? defaultSizeExtraPrices['regular']!,
      'large': sizeExtraPrices['large'] ?? defaultSizeExtraPrices['large']!,
    };
    final map = <String, dynamic>{
      'name': name,
      'description': description,
      'category': category,
      'basePrice': basePrice,
      'sizeExtraPrices': cleanSizeExtraPrices,
      'imageUrl': imageUrl,
      'imagePath': imagePath,
      'isAvailable': isAvailable,
    };

    if (createdAt != null) {
      map['createdAt'] = Timestamp.fromDate(createdAt!);
    }
    if (updatedAt != null) {
      map['updatedAt'] = Timestamp.fromDate(updatedAt!);
    }

    return map;
  }

  factory Product.fromMap(Map<String, dynamic> map, {String? id}) {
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

    final rawExtra = map['sizeExtraPrices'];
    final rawPrice = map['basePrice'] ?? map['price'];

    final normalized = Product.normalizePricing(
      rawBasePrice: rawPrice,
      rawExtra: rawExtra,
    );

    return Product(
      id: id ?? map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      category: map['category'] as String? ?? 'Coffee',
      basePrice: normalized.basePrice,
      sizeExtraPrices: normalized.sizeExtraPrices,
      imageUrl: map['imageUrl'] as String?,
      imagePath: map['imagePath'] as String?,
      isAvailable: map['isAvailable'] as bool? ?? true,
      createdAt: parseTimestamp(map['createdAt']),
      updatedAt: parseTimestamp(map['updatedAt']),
    );
  }

  factory Product.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Product.fromMap(data, id: doc.id);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Product && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Product(id: $id, name: $name, category: $category, basePrice: $basePrice, isAvailable: $isAvailable)';
  }
}
