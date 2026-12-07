# Integrasi Supabase Storage — Karasko Mobile App

Dokumen ini menjelaskan langkah manual untuk mengaktifkan Supabase Storage sebagai
penyimpan gambar produk Karasko. Firebase Authentication dan Cloud Firestore tetap
menjadi backend utama.

## 1. Buat project Supabase

1. Masuk ke https://supabase.com dan buat project baru.
2. Catat **Project URL** dan **publishable/anon key** dari Settings > API.
3. Jangan gunakan service role key di aplikasi Flutter.

## 2. Buat bucket `karasko-images`

1. Buka Storage > Buckets.
2. Buat bucket dengan nama `karasko-images`.
3. Aktifkan **Public bucket** agar gambar dapat dibaca publik.

## 3. Aktifkan Firebase sebagai Third-Party Auth provider

1. Di Supabase Dashboard, buka Authentication > Third-party.
2. Tambahkan provider **Firebase Auth**.
3. Isi **Firebase Project ID**: `karasko-app`.
4. Simpan.

## 4. Siapkan custom claims Firebase

Supabase membutuhkan claim `role: authenticated` pada Firebase ID Token, serta
`karasko_role: admin` untuk admin.

1. Buat service account Firebase (Firebase Console > Project settings > Service accounts).
2. Download JSON service account ke lokasi lokal (jangan commit ke repo).
3. Set environment variable:

   ```bash
   export GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json
   ```

4. Install dependency skrip:

   ```bash
   cd scripts
   npm install
   ```

5. Jalankan dry-run:

   ```bash
   npm run dry-run
   ```

6. Periksa output. Jika benar, jalankan sinkronisasi:

   ```bash
   npm run sync
   ```

7. Ulangi sinkronisasi setiap ada admin baru atau perubahan role.

## 5. Jalankan SQL Storage RLS

1. Buka Supabase Dashboard > SQL Editor.
2. Jalankan isi file `supabase/storage_policies.sql`.
3. Pastikan RLS tetap aktif.

## 6. Isi konfigurasi Flutter

Aplikasi membaca konfigurasi Supabase dari `--dart-define`:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable-key>
```

Jika konfigurasi kosong, aplikasi tetap berjalan tetapi upload gambar akan gagal
dengan pesan yang jelas.

## 7. Jalankan aplikasi

```bash
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...
```

## 8. Uji fitur

- Tambah produk dengan gambar: pilih file, upload, produk tampil dengan gambar.
- Edit produk: ganti gambar, gambar lama dihapus setelah referensi baru tersimpan.
- Hapus produk: dokumen dan gambar dihapus.
- Customer: hanya dapat membaca gambar publik.

## 9. Troubleshooting

- **401/403 saat upload**: pastikan custom claims sudah disinkronkan dan pengguna
  login ulang agar token Firebase terbaru memuat claim.
- **RLS menolak**: periksa policy SQL dan claim `karasko_role`.
- **Upload gagal karena ukuran**: batas default 5 MB.
- **Gambar tidak tampil**: pastikan bucket public dan URL valid.

## Batasan keamanan

- Jangan commit service account JSON atau service role key.
- Jangan menonaktifkan RLS.
- Jangan memberi kemampuan Flutter untuk mengubah custom claims.
