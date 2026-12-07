import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/product.dart';
import '../services/product_service.dart';

class ProductProvider extends ChangeNotifier {
  final ProductService _productService;
  final FirebaseAuth _auth;
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<List<Product>>? _productsSubscription;

  List<Product> _products = [];
  bool _isLoading = true;
  bool _isMutating = false;
  String? _errorMessage;
  String? _mutationError;
  bool _isDisposed = false;

  String _selectedCategory = 'Semua';
  String _searchQuery = '';

  ProductProvider({
    ProductService? productService,
    FirebaseAuth? auth,
    bool autoSubscribe = true,
  }) : _productService = productService ?? ProductService(),
       _auth = auth ?? FirebaseAuth.instance {
    if (autoSubscribe) {
      // Jangan langsung subscribe ke Firestore sebelum status autentikasi
      // diketahui. Subscription prematur memicu permission-denied palsu
      // karena rules products memerlukan request.auth != null.
      _startAuthAwareSubscription();
    }
  }

  void _startAuthAwareSubscription() {
    _isLoading = true;
    _errorMessage = null;
    _safeNotifyListeners();

    _authSubscription = _auth.authStateChanges().listen(
      (user) {
        if (_isDisposed) return;
        if (user == null) {
          // Belum login: batalkan subscription lama dan kosongkan data.
          _productsSubscription?.cancel();
          _productsSubscription = null;
          _products = [];
          _isLoading = false;
          _errorMessage = null;
          _safeNotifyListeners();
        } else {
          // Auth siap: mulai subscription Firestore baru.
          initRealtimeListener();
        }
      },
      onError: (error) {
        if (_isDisposed) return;
        // Batalkan subscription produk dan reset state yang relevan.
        _productsSubscription?.cancel();
        _productsSubscription = null;
        _products = [];
        _isLoading = false;
        _errorMessage = error.toString();
        _safeNotifyListeners();
      },
    );
  }

  List<Product> get products => List.unmodifiable(_products);
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;
  String? get mutationError => _mutationError;
  int get totalProducts => _products.length;

  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;

  /// Kategori unik yang diekstrak dari daftar produk Firestore
  List<String> get categories {
    final set = _products.map((p) => p.category).toSet().toList();
    set.sort();
    return set;
  }

  /// Daftar produk yang sudah difilter berdasarkan kategori dan kata kunci pencarian
  List<Product> get filteredProducts {
    return _products.where((product) {
      final matchesCategory =
          _selectedCategory == 'Semua' ||
          product.category.toLowerCase() == _selectedCategory.toLowerCase();

      final query = _searchQuery.toLowerCase().trim();
      final matchesSearch =
          query.isEmpty ||
          product.name.toLowerCase().contains(query) ||
          product.description.toLowerCase().contains(query);

      return matchesCategory && matchesSearch;
    }).toList();
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  void setCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    _safeNotifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _safeNotifyListeners();
  }

  void clearFilters() {
    _selectedCategory = 'Semua';
    _searchQuery = '';
    _safeNotifyListeners();
  }

  void clearErrors() {
    _errorMessage = null;
    _mutationError = null;
    _safeNotifyListeners();
  }

  List<Product> getProductsByCategory(String category) {
    if (category.toLowerCase() == 'semua') {
      return List.unmodifiable(_products);
    }
    return _products
        .where(
          (product) => product.category.toLowerCase() == category.toLowerCase(),
        )
        .toList();
  }

  List<Product> searchProducts(String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return List.unmodifiable(_products);
    return _products.where((product) {
      return product.name.toLowerCase().contains(q) ||
          product.description.toLowerCase().contains(q);
    }).toList();
  }

  Product? getProductById(String id) {
    for (final product in _products) {
      if (product.id == id) {
        return product;
      }
    }
    return null;
  }

  /// Memulai listener realtime Firestore.
  /// Membatalkan subscription lama sebelum membuat subscription baru.
  void initRealtimeListener() {
    // Hindari subscription jika sesi Auth belum siap.
    if (_auth.currentUser == null) {
      _products = [];
      _isLoading = true;
      _errorMessage = null;
      _safeNotifyListeners();
      return;
    }

    // Batalkan subscription lama dan kosongkan data sebelum subscription baru.
    _productsSubscription?.cancel();
    _productsSubscription = null;
    _products = [];
    _isLoading = true;
    _errorMessage = null;
    _safeNotifyListeners();

    _productsSubscription = _productService.getProductsStream().listen(
      (products) {
        if (_isDisposed) return;
        _products = products;
        _isLoading = false;
        _errorMessage = null;
        _safeNotifyListeners();
      },
      onError: (error) {
        if (_isDisposed) return;
        // Bersihkan referensi subscription yang gagal.
        _productsSubscription?.cancel();
        _productsSubscription = null;
        _products = [];
        _isLoading = false;
        _errorMessage = error.toString();
        _safeNotifyListeners();
      },
    );
  }

  /// Membatalkan subscription realtime listener
  void cancelRealtimeListener() {
    _productsSubscription?.cancel();
    _productsSubscription = null;
  }

  /// Menambahkan produk baru secara asinkron ke Firestore.
  /// Menggunakan `_isMutating` agar tidak mengunci tampilan list produk (`_isLoading`).
  Future<bool> addProduct(Product product) async {
    _isMutating = true;
    _mutationError = null;
    _safeNotifyListeners();

    try {
      await _productService.addProduct(product);
      if (_isDisposed) return true;
      _isMutating = false;
      _safeNotifyListeners();
      return true;
    } catch (e) {
      if (_isDisposed) return false;
      _isMutating = false;
      _mutationError = e.toString();
      _errorMessage = e.toString();
      _safeNotifyListeners();
      return false;
    }
  }

  /// Memperbarui produk secara asinkron di Firestore.
  Future<bool> updateProduct(Product product) async {
    _isMutating = true;
    _mutationError = null;
    _safeNotifyListeners();

    try {
      await _productService.updateProduct(product);
      if (_isDisposed) return true;
      _isMutating = false;
      _safeNotifyListeners();
      return true;
    } catch (e) {
      if (_isDisposed) return false;
      _isMutating = false;
      _mutationError = e.toString();
      _errorMessage = e.toString();
      _safeNotifyListeners();
      return false;
    }
  }

  /// Overload untuk kompatibilitas jika dipanggil dengan (id, product)
  Future<bool> updateProductById(String id, Product updatedProduct) async {
    final productToUpdate = updatedProduct.id == id
        ? updatedProduct
        : updatedProduct.copyWith(id: id);
    return updateProduct(productToUpdate);
  }

  /// Menghapus produk secara asinkron dari Firestore.
  Future<bool> deleteProduct(String id) async {
    _isMutating = true;
    _mutationError = null;
    _safeNotifyListeners();

    try {
      await _productService.deleteProduct(id);
      if (_isDisposed) return true;
      _isMutating = false;
      _safeNotifyListeners();
      return true;
    } catch (e) {
      if (_isDisposed) return false;
      _isMutating = false;
      _mutationError = e.toString();
      _errorMessage = e.toString();
      _safeNotifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _authSubscription?.cancel();
    _authSubscription = null;
    _productsSubscription?.cancel();
    _productsSubscription = null;
    super.dispose();
  }
}
