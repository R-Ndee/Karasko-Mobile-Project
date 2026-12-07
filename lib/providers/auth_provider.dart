import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';

enum AuthStatus { initial, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;

  AppUser? _user;
  bool _isLoading = false;
  String? _errorMessage;
  AuthStatus _status = AuthStatus.initial;

  StreamSubscription<User?>? _authStateSubscription;

  AuthProvider({AuthService? authService})
    : _authService = authService ?? AuthService() {
    // Menjaga state lokal tetap sinkron bila sesi berakhir di luar alur UI
    // (mis. token dicabut, akun dihapus, atau signOut dari tempat lain).
    _authStateSubscription = _authService.authStateChanges.listen(
      _onAuthStateChanged,
    );
  }

  void _onAuthStateChanged(User? user) {
    if (user == null && _status == AuthStatus.authenticated) {
      _user = null;
      _status = AuthStatus.unauthenticated;
      _errorMessage = null;
      notifyListeners();
    }
  }

  AppUser? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  AuthStatus get status => _status;

  bool get isAuthenticated => _user != null;
  bool get isAdmin => _user?.isAdmin ?? false;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> checkSession() async {
    _isLoading = true;
    notifyListeners();

    try {
      final currentUser = _authService.currentUser;
      if (currentUser != null) {
        _user = await _authService.getCurrentUserData(currentUser);
        _status = AuthStatus.authenticated;
      } else {
        _user = null;
        _status = AuthStatus.unauthenticated;
      }
      _errorMessage = null;
    } catch (e) {
      _user = null;
      _status = AuthStatus.unauthenticated;
      _errorMessage = _mapFirebaseError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _authService.signIn(email: email, password: password);
      _status = AuthStatus.authenticated;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = _mapFirebaseError(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String? phoneNumber,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _authService.register(
        name: name,
        email: email,
        password: password,
        phoneNumber: phoneNumber,
      );
      _status = AuthStatus.authenticated;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = _mapFirebaseError(e);
      notifyListeners();
      return false;
    }
  }

  /// Memperbarui nama user pada profil Firestore dan state lokal.
  Future<bool> updateName(String name) async {
    final current = _user ?? await _authService.getCurrentUserData();
    if (current == null) return false;

    try {
      await _authService.updateProfileName(uid: current.uid, name: name);
      _user = current.copyWith(name: name.trim());
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _mapFirebaseError(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _authService.signOut();
    } finally {
      _user = null;
      _status = AuthStatus.unauthenticated;
      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
    }
  }

  String _mapFirebaseError(dynamic error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
          return 'Pengguna dengan email ini tidak ditemukan.';
        case 'wrong-password':
          return 'Kata sandi yang Anda masukkan salah.';
        case 'invalid-credential':
          return 'Email atau kata sandi tidak sesuai.';
        case 'email-already-in-use':
          return 'Alamat email ini sudah terdaftar. Silakan masuk.';
        case 'invalid-email':
          return 'Format alamat email tidak valid.';
        case 'weak-password':
          return 'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.';
        case 'user-disabled':
          return 'Akun ini telah dinonaktifkan. Hubungi admin.';
        case 'too-many-requests':
          return 'Terlalu banyak percobaan gagal. Silakan coba lagi nanti.';
        case 'network-request-failed':
          return 'Koneksi gagal. Periksa koneksi internet Anda.';
        case 'operation-not-allowed':
          return 'Metode autentikasi ini belum diaktifkan di Firebase Console.';
        default:
          return error.message ?? 'Terjadi kesalahan autentikasi.';
      }
    } else if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return 'Akses ditolak oleh Firestore Security Rules '
            '(permission-denied). Pastikan firestore.rules sudah dideploy '
            'ke project Firebase.';
      }
      return error.message ?? 'Terjadi kesalahan pada layanan Firebase.';
    }
    return error.toString();
  }

  @override
  void dispose() {
    _authStateSubscription?.cancel();
    _authStateSubscription = null;
    super.dispose();
  }
}
