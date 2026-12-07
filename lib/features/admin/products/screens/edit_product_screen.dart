import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../services/storage_service.dart';

import '../../../../core/constants/themes/color_constants.dart';
import '../../../../core/constants/themes/size_constants.dart';
import '../../../../core/constants/themes/typography_constants.dart';
import '../../../../models/product.dart';
import '../../../../providers/product_provider.dart';

class EditProductScreen extends StatefulWidget {
  final Product product;

  const EditProductScreen({super.key, required this.product});

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _regularPriceController;
  late final TextEditingController _largePriceController;
  late final TextEditingController _descriptionController;

  File? _selectedImage;
  String? _existingImageUrl;
  String? _existingImagePath;
  bool _isUploadingImage = false;
  double _uploadProgress = 0;

  late String _selectedCategory;
  late bool _isAvailable;
  bool _isSubmitting = false;

  final List<String> _categories = ['Coffee', 'Non-Coffee'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.product.name);
    _priceController = TextEditingController(
      text: widget.product.basePrice.toString(),
    );

    // Mempertahankan nilai harga tambahan yang sudah diatur sebelumnya
    final regular = widget.product.sizeExtraPrices['regular'] ?? 0;
    final large = widget.product.sizeExtraPrices['large'] ?? 4000;

    _regularPriceController = TextEditingController(text: regular.toString());
    _largePriceController = TextEditingController(text: large.toString());
    _descriptionController = TextEditingController(
      text: widget.product.description,
    );
    _existingImageUrl = widget.product.imageUrl;
    _existingImagePath = widget.product.imagePath;

    _selectedCategory = _categories.contains(widget.product.category)
        ? widget.product.category
        : (_categories.firstWhere(
            (c) => c.toLowerCase() == widget.product.category.toLowerCase(),
            orElse: () => widget.product.category,
          ));
    _isAvailable = widget.product.isAvailable;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _regularPriceController.dispose();
    _largePriceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String? _validateExtraPrice(String? value, String sizeName) {
    if (value == null || value.trim().isEmpty) {
      return '$sizeName wajib diisi';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null) {
      return 'Harus berupa angka';
    }
    if (parsed < 0) {
      return 'Tidak boleh negatif';
    }
    return null;
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    String? uploadedImageUrl;
    String? uploadedImagePath;
    try {
      final basePrice = int.parse(_priceController.text.trim());
      final regularExtra = int.parse(_regularPriceController.text.trim());
      final largeExtra = int.parse(_largePriceController.text.trim());

      String? imageUrl = _existingImageUrl;
      if (_selectedImage != null) {
        setState(() {
          _isUploadingImage = true;
          _uploadProgress = 0;
        });
        try {
          final uploaded = await StorageService().uploadProductImage(
            file: _selectedImage!,
            onProgress: (progress) {
              if (mounted) {
                setState(() => _uploadProgress = progress);
              }
            },
          );
          imageUrl = uploaded.url;
          uploadedImageUrl = uploaded.url;
          uploadedImagePath = uploaded.path;
        } catch (e) {
          if (!mounted) return;
          setState(() => _isUploadingImage = false);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('Gagal mengunggah gambar: $e'),
                backgroundColor: const Color(0xFFB44B42),
                behavior: SnackBarBehavior.floating,
              ),
            );
          return;
        }
        if (!mounted) return;
        setState(() => _isUploadingImage = false);
      }

      final resolvedImagePath = _selectedImage != null
          ? uploadedImagePath
          : _existingImagePath;

      final updatedProduct = widget.product.copyWith(
        name: _nameController.text.trim(),
        category: _selectedCategory,
        basePrice: basePrice,
        sizeExtraPrices: {'regular': regularExtra, 'large': largeExtra},
        imageUrl: imageUrl,
        imagePath: resolvedImagePath,
        isAvailable: _isAvailable,
        description: _descriptionController.text.trim(),
      );

      final oldImageUrl = _existingImageUrl;
      final oldImagePath = _existingImagePath;

      final success = await context.read<ProductProvider>().updateProduct(
        updatedProduct,
      );

      if (!mounted) return;

      if (success) {
        if (_selectedImage != null) {
          // Hapus gambar lama setelah gambar pengganti berhasil tersimpan.
          StorageService()
              .deleteProductImage(
                imagePath: oldImagePath,
                imageUrl: oldImageUrl,
              )
              .catchError((_) {});
        }
        Navigator.pop(context, true);
      } else {
        // Bersihkan gambar baru yang sudah terunggah jika Firestore gagal.
        if (uploadedImageUrl != null && uploadedImageUrl != _existingImageUrl) {
          StorageService()
              .deleteProductImage(
                imagePath: uploadedImagePath,
                imageUrl: uploadedImageUrl,
              )
              .catchError((_) {});
        }
        final error =
            context.read<ProductProvider>().mutationError ??
            context.read<ProductProvider>().errorMessage ??
            'Gagal memperbarui produk di Firestore.';

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(error),
              backgroundColor: const Color(0xFFB44B42),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Terjadi kesalahan: $e'),
              backgroundColor: const Color(0xFFB44B42),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _isUploadingImage = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BaseColor.cream,
      appBar: AppBar(
        backgroundColor: BaseColor.cream,
        surfaceTintColor: BaseColor.transparent,
        elevation: 0,
        foregroundColor: BaseColor.charcoal,
        title: Text(
          'Edit Produk',
          style: BaseTypography.titleLarge.copyWith(
            color: BaseColor.charcoal,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(BaseSize.s20),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: BaseSize.s16,
                vertical: BaseSize.s12,
              ),
              decoration: BoxDecoration(
                color: BaseColor.caramel.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: BaseColor.caramel.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.edit_note_rounded,
                    color: BaseColor.caramel,
                    size: 22,
                  ),
                  Gap.w8,
                  Expanded(
                    child: Text(
                      'ID Dokumen: ${widget.product.id}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BaseTypography.labelMedium.copyWith(
                        color: BaseColor.caramel,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Gap.h20,
            _buildLabel('Nama Produk'),
            Gap.h8,
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              style: BaseTypography.bodyMedium,
              decoration: _inputDecoration(hint: 'Nama produk'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama produk wajib diisi';
                }
                return null;
              },
            ),
            Gap.h20,
            _buildLabel('Kategori'),
            Gap.h8,
            Wrap(
              spacing: BaseSize.s8,
              children: _categories.map((category) {
                final isSelected =
                    _selectedCategory.toLowerCase() == category.toLowerCase();
                return ChoiceChip(
                  label: Text(category),
                  selected: isSelected,
                  showCheckmark: false,
                  onSelected: (_) {
                    setState(() => _selectedCategory = category);
                  },
                  selectedColor: BaseColor.karasko,
                  backgroundColor: BaseColor.white,
                  labelStyle: BaseTypography.labelMedium.copyWith(
                    color: isSelected ? BaseColor.white : BaseColor.charcoal,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: isSelected
                        ? BaseColor.karasko
                        : const Color(0xFFE6E8E2),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                );
              }).toList(),
            ),
            Gap.h20,
            _buildLabel('Harga Dasar (Rp)'),
            Gap.h8,
            TextFormField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: BaseTypography.bodyMedium,
              decoration: _inputDecoration(hint: '25000', prefixText: 'Rp '),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Harga wajib diisi';
                }
                final parsed = int.tryParse(value.trim());
                if (parsed == null || parsed <= 0) {
                  return 'Harga harus lebih besar dari 0';
                }
                return null;
              },
            ),
            Gap.h20,
            _buildSizeExtraPricesSection(),
            Gap.h20,
            _buildAvailabilitySwitch(),
            Gap.h20,
            _buildLabel('Deskripsi Produk (Opsional)'),
            Gap.h8,
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              style: BaseTypography.bodyMedium,
              decoration: _inputDecoration(
                hint: 'Tuliskan cita rasa atau komposisi singkat produk...',
              ),
            ),
            Gap.h20,
            _buildLabel('Gambar Produk (Opsional)'),
            Gap.h8,
            _buildImagePickerSection(),
            Gap.h32,
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: (_isSubmitting || _isUploadingImage)
                    ? null
                    : _saveChanges,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: BaseColor.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _isSubmitting
                      ? 'Menyimpan Perubahan...'
                      : 'Simpan Perubahan ke Firestore',
                  style: BaseTypography.labelLarge.copyWith(
                    color: BaseColor.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: BaseColor.karasko,
                  foregroundColor: BaseColor.white,
                  elevation: 0,
                  shape: const StadiumBorder(),
                ),
              ),
            ),
            Gap.h12,
            SizedBox(
              width: double.infinity,
              height: 48,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Batal',
                  style: BaseTypography.labelLarge.copyWith(
                    color: BaseColor.charcoal.withValues(alpha: 0.65),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSizeExtraPricesSection() {
    return Container(
      padding: const EdgeInsets.all(BaseSize.s16),
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEDE8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_cafe_outlined,
                color: BaseColor.karasko,
                size: 20,
              ),
              Gap.w8,
              Text(
                'Tambahan Harga Ukuran Cup',
                style: BaseTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: BaseColor.charcoal,
                ),
              ),
            ],
          ),
          Gap.h4,
          Text(
            'Nilai yang tersimpan sebelumnya dipertahankan dan dapat disesuaikan.',
            style: BaseTypography.bodySmall.copyWith(
              color: BaseColor.charcoal.withValues(alpha: 0.6),
              fontSize: 11,
            ),
          ),
          Gap.h14,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSubLabel('Regular'),
                    Gap.h6,
                    TextFormField(
                      controller: _regularPriceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: BaseTypography.bodySmall,
                      decoration: _compactInputDecoration(hint: '0'),
                      validator: (v) => _validateExtraPrice(v, 'Regular'),
                    ),
                  ],
                ),
              ),
              Gap.w8,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSubLabel('Large'),
                    Gap.h6,
                    TextFormField(
                      controller: _largePriceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: BaseTypography.bodySmall,
                      decoration: _compactInputDecoration(hint: '4000'),
                      validator: (v) => _validateExtraPrice(v, 'Large'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
    );
    if (result.isNotEmpty && result.first.path != null) {
      setState(() => _selectedImage = File(result.first.path!));
    }
  }

  Widget _buildImagePickerSection() {
    return Container(
      padding: const EdgeInsets.all(BaseSize.s16),
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEDE8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_selectedImage != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                _selectedImage!,
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            Gap.h12,
          ] else if (_existingImageUrl != null &&
              _existingImageUrl!.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                _existingImageUrl!,
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  height: 160,
                  color: const Color(0xFFF7F8F5),
                  child: const Center(child: Icon(Icons.broken_image_outlined)),
                ),
              ),
            ),
            Gap.h12,
          ] else
            Container(
              height: 120,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF7F8F5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E4DE)),
              ),
              child: const Center(
                child: Icon(Icons.image_outlined, size: 40, color: Colors.grey),
              ),
            ),
          Gap.h12,
          if (_isUploadingImage) ...[
            LinearProgressIndicator(value: _uploadProgress),
            Gap.h8,
            Text(
              'Mengunggah gambar... ${(_uploadProgress * 100).toStringAsFixed(0)}%',
              style: BaseTypography.bodySmall,
            ),
            Gap.h12,
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isUploadingImage ? null : _pickImage,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Ganti Gambar'),
                ),
              ),
              if (_selectedImage != null) ...[
                Gap.w8,
                Expanded(
                  child: TextButton.icon(
                    onPressed: _isUploadingImage
                        ? null
                        : () => setState(() => _selectedImage = null),
                    icon: const Icon(Icons.close),
                    label: const Text('Batal Pilih'),
                  ),
                ),
              ],
            ],
          ),
          Gap.h6,
          Text(
            'Format yang didukung: JPG, JPEG, PNG, WebP.',
            style: BaseTypography.bodySmall.copyWith(
              color: BaseColor.charcoal.withValues(alpha: 0.6),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailabilitySwitch() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BaseSize.s16,
        vertical: BaseSize.s10,
      ),
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEDE8)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isAvailable
                      ? const Color(0xFF28734F)
                      : const Color(0xFFB44B42),
                ),
              ),
              Gap.w12,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ketersediaan Produk',
                    style: BaseTypography.titleSmall.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    _isAvailable
                        ? 'Tersedia untuk dipesan pelanggan'
                        : 'Produk tidak tersedia / habis',
                    style: BaseTypography.bodySmall.copyWith(
                      color: BaseColor.charcoal.withValues(alpha: 0.6),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Switch.adaptive(
            value: _isAvailable,
            activeTrackColor: BaseColor.karasko,
            onChanged: (val) => setState(() => _isAvailable = val),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: BaseTypography.titleSmall.copyWith(
        color: BaseColor.charcoal,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _buildSubLabel(String text) {
    return Text(
      text,
      style: BaseTypography.labelSmall.copyWith(
        color: BaseColor.charcoal.withValues(alpha: 0.8),
        fontWeight: FontWeight.w600,
      ),
    );
  }

  InputDecoration _compactInputDecoration({required String hint}) {
    return InputDecoration(
      hintText: hint,
      prefixText: '+',
      prefixStyle: BaseTypography.bodySmall.copyWith(
        color: BaseColor.charcoal,
        fontWeight: FontWeight.w600,
      ),
      filled: true,
      fillColor: const Color(0xFFF7F8F5),
      contentPadding: const EdgeInsets.symmetric(
        vertical: BaseSize.s10,
        horizontal: BaseSize.s10,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE2E4DE)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: BaseColor.karasko, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFB44B42)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFB44B42), width: 1.5),
      ),
    );
  }

  InputDecoration _inputDecoration({required String hint, String? prefixText}) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefixText,
      prefixStyle: BaseTypography.bodyMedium.copyWith(
        color: BaseColor.charcoal,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: BaseTypography.bodyMedium.copyWith(
        color: BaseColor.charcoal.withValues(alpha: 0.4),
      ),
      filled: true,
      fillColor: BaseColor.white,
      contentPadding: const EdgeInsets.symmetric(
        vertical: BaseSize.s16,
        horizontal: BaseSize.s16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFECEDE8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: BaseColor.karasko, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFB44B42)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFB44B42), width: 1.5),
      ),
    );
  }
}
