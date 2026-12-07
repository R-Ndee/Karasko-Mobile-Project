import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';

class ProductService {
  final FirebaseFirestore _firestore;
  final CollectionReference<Map<String, dynamic>> _productsCollection;

  ProductService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _productsCollection = (firestore ?? FirebaseFirestore.instance)
          .collection('products');

  FirebaseFirestore get firestore => _firestore;
  CollectionReference<Map<String, dynamic>> get productsCollection =>
      _productsCollection;

  /// Stream semua produk secara realtime dari collection `products`.
  Stream<List<Product>> getProductsStream() {
    return _productsCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList();
    });
  }

  /// Alias stream produk
  Stream<List<Product>> streamProducts() => getProductsStream();

  /// Mengambil satu produk berdasarkan ID dokumen.
  Future<Product?> getProductById(String id) async {
    final doc = await _productsCollection.doc(id).get();
    if (!doc.exists || doc.data() == null) return null;
    return Product.fromFirestore(doc);
  }

  /// Menambahkan produk baru ke Firestore.
  /// Jika `product.id` ditentukan, dicek melalui transaksi agar tidak menimpa dokumen yang sudah ada.
  /// Service mengatur `createdAt` dan `updatedAt` menggunakan `FieldValue.serverTimestamp()`.
  Future<Product> addProduct(Product product) async {
    final docRef = product.id.isNotEmpty
        ? _productsCollection.doc(product.id)
        : _productsCollection.doc();

    final data = product.toMap();
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();

    if (product.id.isNotEmpty) {
      // Gunakan transaksi untuk memastikan custom ID tidak menimpa dokumen lama
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(docRef);
        if (snapshot.exists) {
          throw StateError(
            'Produk dengan ID "${product.id}" sudah ada di database.',
          );
        }
        transaction.set(docRef, data);
      });
    } else {
      await docRef.set(data);
    }

    return product.copyWith(
      id: docRef.id,
      createdAt: product.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  /// Memperbarui produk di Firestore.
  /// Tidak mengubah `createdAt`.
  /// Jika ID produk tidak ditemukan di Firestore, melempar error yang jelas.
  Future<void> updateProduct(Product product) async {
    if (product.id.trim().isEmpty) {
      throw ArgumentError('ID produk tidak boleh kosong untuk pembaruan.');
    }

    final docRef = _productsCollection.doc(product.id);
    final snapshot = await docRef.get();
    if (!snapshot.exists) {
      throw StateError(
        'Produk dengan ID "${product.id}" tidak ditemukan di database.',
      );
    }

    final data = product.toMap();
    // Jangan ubah createdAt pada operasi update
    data.remove('createdAt');
    data['updatedAt'] = FieldValue.serverTimestamp();

    await docRef.update(data);
  }

  /// Menghapus produk dari Firestore berdasarkan ID dokumen.
  Future<void> deleteProduct(String id) async {
    if (id.trim().isEmpty) {
      throw ArgumentError('ID produk tidak boleh kosong untuk penghapusan.');
    }

    final docRef = _productsCollection.doc(id);
    final snapshot = await docRef.get();
    if (!snapshot.exists) {
      throw StateError('Produk dengan ID "$id" tidak ditemukan di database.');
    }

    await docRef.delete();
  }
}
