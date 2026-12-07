import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/cart_item.dart';
import '../models/order_model.dart';
import '../services/order_service.dart';

class OrderProvider extends ChangeNotifier {
  final OrderService _orderService;

  List<OrderModel> _orders = [];
  bool _isLoading = false;
  String? _errorMessage;

  StreamSubscription<List<OrderModel>>? _ordersSubscription;
  String? _currentCustomerId;
  bool _isAdminListening = false;
  bool _isDisposed = false;

  OrderProvider({OrderService? orderService})
    : _orderService = orderService ?? OrderService();

  List<OrderModel> get orders => List.unmodifiable(_orders);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  OrderModel? get latestOrder {
    if (_orders.isEmpty) return null;
    return _orders.last;
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Memulai stream pesanan untuk customer berdasarkan customerId.
  /// Mencegah pembuatan ulang subscription jika customerId sama.
  void initCustomerOrders(String customerId) {
    if (customerId.isEmpty) return;
    if (_currentCustomerId == customerId && _ordersSubscription != null) {
      return;
    }

    _cancelSubscription();
    _currentCustomerId = customerId;
    _isAdminListening = false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _ordersSubscription = _orderService
        .getCustomerOrdersStream(customerId)
        .listen(
          (orders) {
            if (_isDisposed) return;
            _orders = orders;
            _isLoading = false;
            _errorMessage = null;
            notifyListeners();
          },
          onError: (error) {
            if (_isDisposed) return;
            // Stream Firestore berhenti setelah error. Reset subscription agar
            // tombol "Coba Lagi" benar-benar membuat listener baru.
            _ordersSubscription = null;
            _currentCustomerId = null;
            _isLoading = false;
            _errorMessage = _cleanErrorMessage(error);
            notifyListeners();
          },
        );
  }

  /// Memulai stream semua pesanan untuk admin.
  void initAdminOrders() {
    if (_isAdminListening && _ordersSubscription != null) {
      return;
    }

    _cancelSubscription();
    _currentCustomerId = null;
    _isAdminListening = true;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _ordersSubscription = _orderService.getOrdersStream().listen(
      (orders) {
        if (_isDisposed) return;
        _orders = orders;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (error) {
        if (_isDisposed) return;
        _ordersSubscription = null;
        _isAdminListening = false;
        _isLoading = false;
        _errorMessage = _cleanErrorMessage(error);
        notifyListeners();
      },
    );
  }

  /// Membuat pesanan baru ke Firestore melalui OrderService.
  /// Mengembalikan OrderModel jika berhasil, atau null jika gagal.
  Future<OrderModel?> createOrder({
    required String customerId,
    required String customerName,
    required List<CartItem> cartItems,
    required String paymentMethod,
    required String orderType,
    required bool useEcoPackaging,
    required String orderNote,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final order = await _orderService.createOrder(
        customerId: customerId,
        customerName: customerName,
        cartItems: cartItems,
        paymentMethod: paymentMethod,
        orderType: orderType,
        useEcoPackaging: useEcoPackaging,
        orderNote: orderNote,
      );

      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
      return order;
    } catch (e) {
      _isLoading = false;
      _errorMessage = _cleanErrorMessage(e);
      notifyListeners();
      return null;
    }
  }

  /// Memperbarui status pesanan di Firestore (khusus admin).
  /// Mengembalikan boolean true jika berhasil, false jika gagal.
  Future<bool> updateOrderStatus(String orderId, String newStatus) async {
    _errorMessage = null;
    try {
      await _orderService.updateOrderStatus(orderId, newStatus);
      return true;
    } catch (e) {
      _errorMessage = _cleanErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  String _cleanErrorMessage(dynamic error) {
    final msg = error.toString();
    if (msg.startsWith('Exception: ')) {
      return msg.substring(11);
    }
    return msg;
  }

  void _cancelSubscription() {
    _ordersSubscription?.cancel();
    _ordersSubscription = null;
  }

  /// Membersihkan data pesanan dan membatalkan stream saat logout.
  void clearOrders() {
    _cancelSubscription();
    _orders = [];
    _currentCustomerId = null;
    _isAdminListening = false;
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _cancelSubscription();
    super.dispose();
  }
}
