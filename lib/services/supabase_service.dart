import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Konfigurasi dan akses Supabase untuk Karasko.
///
/// Supabase hanya digunakan sebagai Storage. Autentikasi tetap memakai
/// Firebase Authentication; token Firebase ID dikirim sebagai Third-Party Auth
/// token ke Supabase.
class SupabaseService {
  SupabaseService._();

  /// Nama bucket Storage untuk gambar produk.
  static const String bucketName = 'karasko-images';

  /// Folder yang diizinkan untuk gambar produk.
  static const String productsFolder = 'products';

  // Nilai diisi melalui `--dart-define` saat build/run, misalnya:
  //   flutter run \
  //     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  //     --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
  static const String _url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String _publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: '',
  );

  static bool _initialized = false;

  static bool get isConfigured => _initialized;

  static String get url => _url;
  static String get publishableKey => _publishableKey;

  /// Inisialisasi Supabase jika konfigurasi tersedia.
  ///
  /// Jika konfigurasi kosong, aplikasi tetap berjalan; fitur upload gambar
  /// akan menampilkan error yang jelas.
  static Future<void> initialize() async {
    if (_url.isEmpty || _publishableKey.isEmpty) {
      _initialized = false;
      debugPrint(
        'Supabase belum dikonfigurasi (SUPABASE_URL / '
        'SUPABASE_PUBLISHABLE_KEY kosong). Fitur storage dinonaktifkan.',
      );
      return;
    }

    try {
      await Supabase.initialize(
        url: _url,
        publishableKey: _publishableKey,
        accessToken: () async {
          final user = FirebaseAuth.instance.currentUser;
          if (user == null) return null;
          // Token diperbarui otomatis oleh Firebase saat kedaluwarsa.
          return user.getIdToken();
        },
      );
      _initialized = true;
    } catch (e) {
      _initialized = false;
      debugPrint('Gagal menginisialisasi Supabase: $e');
    }
  }

  static SupabaseClient get client => Supabase.instance.client;
}
