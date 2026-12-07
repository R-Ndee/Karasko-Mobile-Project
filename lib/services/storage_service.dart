import 'dart:io';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'supabase_service.dart';

/// Referensi hasil unggah gambar produk.
class UploadedImage {
  const UploadedImage({required this.url, required this.path});

  /// Public URL untuk menampilkan gambar.
  final String url;

  /// Path objek di Supabase Storage (bucket `karasko-images`).
  final String path;
}

/// Layanan upload/hapus gambar produk menggunakan Supabase Storage.
///
/// Supabase diinisialisasi dengan Firebase ID Token (Third-Party Auth).
/// Aplikasi hanya memakai publishable/anon key; service role key tidak
/// pernah dipakai di Flutter.
class StorageService {
  StorageService();

  static const Set<String> supportedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  /// Batas ukuran file yang diunggah (5 MB).
  static const int maxFileSizeBytes = 5 * 1024 * 1024;

  static const Uuid _uuid = Uuid();

  static bool isSupportedPath(String path) {
    final ext = path.split('.').last.toLowerCase();
    return supportedExtensions.contains(ext);
  }

  static String _contentType(String ext) {
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'application/octet-stream';
    }
  }

  static bool get isConfigured => SupabaseService.isConfigured;

  /// Mengunggah file gambar produk ke Supabase Storage dan mengembalikan
  /// URL publik serta path objek.
  ///
  /// [onProgress] dipertahankan untuk kompatibilitas UI; Supabase client ini
  /// tidak menyediakan progress granular, sehingga callback dipanggil pada
  /// awal dan akhir proses.
  Future<UploadedImage> uploadProductImage({
    required File file,
    String? productId,
    void Function(double progress)? onProgress,
  }) async {
    if (!SupabaseService.isConfigured) {
      throw StateError(
        'Supabase belum dikonfigurasi. Isi SUPABASE_URL dan '
        'SUPABASE_PUBLISHABLE_KEY sesuai dokumentasi.',
      );
    }

    final ext = file.path.split('.').last.toLowerCase();
    if (!supportedExtensions.contains(ext)) {
      throw FormatException(
        'Format gambar tidak didukung. Gunakan JPG, JPEG, PNG, atau WebP.',
      );
    }

    final size = await file.length();
    if (size <= 0) {
      throw FormatException('File gambar kosong atau tidak valid.');
    }
    if (size > maxFileSizeBytes) {
      throw FormatException(
        'Ukuran gambar melebihi batas ${maxFileSizeBytes ~/ (1024 * 1024)} MB.',
      );
    }

    // Validasi konten file, bukan hanya ekstensi nama file.
    final headerBytes = await _readHeaderBytes(file);
    if (!isValidImageBytes(headerBytes, ext)) {
      throw FormatException(
        'File bukan gambar valid atau kontennya tidak sesuai ekstensi.',
      );
    }

    final path = generateProductImagePath(productId, ext);

    onProgress?.call(0);
    try {
      await SupabaseService.client.storage
          .from(SupabaseService.bucketName)
          .upload(
            path,
            file,
            fileOptions: FileOptions(contentType: _contentType(ext)),
          );
    } catch (e) {
      throw Exception('Gagal mengunggah gambar ke Supabase Storage: $e');
    }
    onProgress?.call(1);

    final url = SupabaseService.client.storage
        .from(SupabaseService.bucketName)
        .getPublicUrl(path);

    return UploadedImage(url: url, path: path);
  }

  /// Menentukan apakah sebuah path relatif berasal dari folder produk Karasko.
  static bool isValidProductPath(String? path) {
    if (path == null) return false;
    final trimmed = path.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.contains('..') || trimmed.startsWith('/')) return false;
    return trimmed.startsWith('${SupabaseService.productsFolder}/');
  }

  /// Membuat path unik untuk gambar produk (menghindari collision).
  static String generateProductImagePath(String? productId, String ext) {
    final normalizedExt = ext.toLowerCase();
    final id = _uuid.v4();
    return '${SupabaseService.productsFolder}/$id.$normalizedExt';
  }

  /// Membaca beberapa byte awal file untuk validasi konten gambar.
  static Future<Uint8List> _readHeaderBytes(File file) async {
    final raf = await file.open();
    try {
      const length = 16;
      final bytes = await raf.read(length);
      return bytes;
    } finally {
      await raf.close();
    }
  }

  /// Validasi magic bytes gambar terhadap ekstensi yang diklaim.
  static bool isValidImageBytes(Uint8List bytes, String ext) {
    final normalized = ext.toLowerCase();
    if (normalized == 'jpg' || normalized == 'jpeg') {
      return bytes.length >= 3 &&
          bytes[0] == 0xFF &&
          bytes[1] == 0xD8 &&
          bytes[2] == 0xFF;
    }
    if (normalized == 'png') {
      return bytes.length >= 8 &&
          bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4E &&
          bytes[3] == 0x47 &&
          bytes[4] == 0x0D &&
          bytes[5] == 0x0A &&
          bytes[6] == 0x1A &&
          bytes[7] == 0x0A;
    }
    if (normalized == 'webp') {
      return bytes.length >= 12 &&
          bytes[0] == 0x52 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x46 &&
          bytes[8] == 0x57 &&
          bytes[9] == 0x45 &&
          bytes[10] == 0x42 &&
          bytes[11] == 0x50;
    }
    return false;
  }

  /// Mengekstrak path objek Supabase dari URL publik atau path relatif.
  static String? extractStoragePath(String? urlOrPath) {
    if (urlOrPath == null) return null;
    final value = urlOrPath.trim();
    if (value.isEmpty) return null;

    if (isValidProductPath(value)) {
      return value;
    }

    // URL publik Supabase: .../storage/v1/object/public/<bucket>/<path>
    final marker = '/storage/v1/object/public/${SupabaseService.bucketName}/';
    final index = value.indexOf(marker);
    if (index >= 0) {
      // URL harus berasal dari project Supabase yang dikonfigurasi.
      final configuredUri = Uri.tryParse(SupabaseService.url);
      final parsedUri = Uri.tryParse(value);
      if (configuredUri == null ||
          configuredUri.host.isEmpty ||
          parsedUri == null ||
          parsedUri.host != configuredUri.host) {
        return null;
      }

      final path = value.substring(index + marker.length);
      final cleaned = Uri.tryParse(path)?.path ?? path;
      // Hapus query string jika ada.
      final noQuery = cleaned.split('?').first;
      if (isValidProductPath(noQuery)) {
        return noQuery;
      }
    }
    return null;
  }

  /// Menghapus gambar berdasarkan path/URL. Kegagalan diabaikan agar tidak
  /// membatalkan operasi produk utama.
  Future<void> deleteImage(String url) async {
    await deleteProductImage(imageUrl: url);
  }

  /// Menghapus gambar produk dari Supabase Storage jika path-nya valid dan
  /// berasal dari bucket Karasko. Kegagalan tidak dilempar.
  Future<void> deleteProductImage({String? imagePath, String? imageUrl}) async {
    if (!SupabaseService.isConfigured) return;

    final path = (imagePath != null && imagePath.trim().isNotEmpty)
        ? imagePath.trim()
        : extractStoragePath(imageUrl);

    if (!isValidProductPath(path)) return;

    try {
      await SupabaseService.client.storage
          .from(SupabaseService.bucketName)
          .remove([path!]);
    } catch (_) {
      // Abaikan: file mungkin sudah tidak ada atau akses ditolak.
    }
  }
}
