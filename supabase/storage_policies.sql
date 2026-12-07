-- Kebijakan Storage RLS untuk bucket: karasko-images
-- Jalankan secara manual di Supabase SQL Editor setelah bucket dibuat.
-- Jangan menonaktifkan RLS.

-- Pastikan RLS aktif pada storage.objects (default Supabase sudah aktif).
ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

-- Baca publik: siapa pun (termasuk anon) boleh membaca gambar produk.
DROP POLICY IF EXISTS "karasko_images_public_read" ON storage.objects;
CREATE POLICY "karasko_images_public_read"
  ON storage.objects
  FOR SELECT
  USING (
    bucket_id = 'karasko-images'
    AND (storage.foldername(name))[1] = 'products'
  );

-- Upload: hanya admin Karasko, hanya bucket karasko-images, hanya folder products/.
DROP POLICY IF EXISTS "karasko_images_admin_insert" ON storage.objects;
CREATE POLICY "karasko_images_admin_insert"
  ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'karasko-images'
    AND (storage.foldername(name))[1] = 'products'
    AND auth.jwt() ->> 'karasko_role' = 'admin'
  );

-- Update: hanya admin Karasko, dengan pemeriksaan USING dan WITH CHECK.
DROP POLICY IF EXISTS "karasko_images_admin_update" ON storage.objects;
CREATE POLICY "karasko_images_admin_update"
  ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'karasko-images'
    AND (storage.foldername(name))[1] = 'products'
    AND auth.jwt() ->> 'karasko_role' = 'admin'
  )
  WITH CHECK (
    bucket_id = 'karasko-images'
    AND (storage.foldername(name))[1] = 'products'
    AND auth.jwt() ->> 'karasko_role' = 'admin'
  );

-- Delete: hanya admin Karasko.
DROP POLICY IF EXISTS "karasko_images_admin_delete" ON storage.objects;
CREATE POLICY "karasko_images_admin_delete"
  ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'karasko-images'
    AND (storage.foldername(name))[1] = 'products'
    AND auth.jwt() ->> 'karasko_role' = 'admin'
  );
