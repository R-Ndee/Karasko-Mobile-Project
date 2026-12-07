import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/themes/color_constants.dart';
import '../../../../core/constants/themes/size_constants.dart';
import '../../../../core/constants/themes/typography_constants.dart';
import '../../../../models/product.dart';
import '../../../../providers/product_provider.dart';
import '../../../../services/storage_service.dart';
import '../widgets/delete_product_dialog.dart';
import 'add_product_screen.dart';
import 'edit_product_screen.dart';

class AdminProductListScreen extends StatefulWidget {
  const AdminProductListScreen({super.key});

  @override
  State<AdminProductListScreen> createState() => _AdminProductListScreenState();
}

class _AdminProductListScreenState extends State<AdminProductListScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedCategory = 'Semua';

  final List<String> _baseCategories = ['Semua', 'Coffee', 'Non-Coffee'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> _getAllCategories(List<Product> products) {
    return _baseCategories;
  }

  int _categoryCount(List<Product> products, String category) {
    if (category == 'Semua') return products.length;

    return products
        .where(
          (product) => product.category.toLowerCase() == category.toLowerCase(),
        )
        .length;
  }

  void _showFeedback(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError
              ? const Color(0xFFB44B42)
              : BaseColor.karasko,
        ),
      );
  }

  Future<void> _openAddProduct() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddProductScreen()),
    );

    if (result == true && mounted) {
      _showFeedback('Produk berhasil ditambahkan ke Firestore');
    }
  }

  Future<void> _openEditProduct(Product product) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EditProductScreen(product: product)),
    );

    if (result == true && mounted) {
      _showFeedback('${product.name} berhasil diperbarui di Firestore');
    }
  }

  Future<void> _confirmDeleteProduct(Product product) async {
    final isConfirmed = await DeleteProductDialog.show(context, product);
    if (!mounted) return;

    if (isConfirmed == true) {
      final success = await context.read<ProductProvider>().deleteProduct(
        product.id,
      );
      if (!mounted) return;
      if (success) {
        // Bersihkan file gambar di Storage setelah produk berhasil dihapus.
        // Kegagalan penghapusan gambar tidak membatalkan penghapusan produk.
        // ignore: unawaited_futures
        StorageService()
            .deleteProductImage(
              imagePath: product.imagePath,
              imageUrl: product.imageUrl,
            )
            .catchError((_) {});
        _showFeedback('${product.name} telah dihapus dari Firestore');
      } else {
        final error =
            context.read<ProductProvider>().mutationError ??
            'Gagal menghapus produk.';
        _showFeedback(error, isError: true);
      }
    }
  }

  Future<void> _toggleAvailability(Product product, bool newValue) async {
    final updated = product.copyWith(isAvailable: newValue);
    final provider = context.read<ProductProvider>();
    final success = await provider.updateProduct(updated);
    if (!mounted) return;

    if (success) {
      _showFeedback(
        '${product.name} sekarang ${newValue ? "Tersedia" : "Tidak Tersedia"}',
      );
    } else {
      final error =
          provider.mutationError ?? 'Gagal mengubah status ketersediaan.';
      _showFeedback(error, isError: true);
    }
  }

  String _formatPrice(int price) {
    final value = price.toString();
    final formatted = value.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp$formatted';
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = context.watch<ProductProvider>();
    final allProducts = productProvider.products;
    final isLoading = productProvider.isLoading && allProducts.isEmpty;
    final errorMessage = productProvider.errorMessage;

    final categories = _getAllCategories(allProducts);

    final keyword = _searchController.text.toLowerCase().trim();
    final filteredProducts = allProducts.where((product) {
      final matchesSearch =
          keyword.isEmpty ||
          product.name.toLowerCase().contains(keyword) ||
          product.description.toLowerCase().contains(keyword);
      final matchesCategory =
          _selectedCategory == 'Semua' ||
          product.category.toLowerCase() == _selectedCategory.toLowerCase();

      return matchesSearch && matchesCategory;
    }).toList();

    return Scaffold(
      backgroundColor: BaseColor.cream,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      BaseSize.s20,
                      BaseSize.s20,
                      BaseSize.s20,
                      BaseSize.s32,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _buildHeader(),
                        Gap.h24,
                        _buildProductSummary(allProducts),
                        Gap.h24,
                        _buildSearchField(),
                        Gap.h18,
                        _buildCategoryFilter(categories, allProducts),
                        Gap.h24,
                        _buildProductHeading(filteredProducts.length),
                        Gap.h14,
                        if (isLoading)
                          _buildLoadingState()
                        else if (errorMessage != null && allProducts.isEmpty)
                          _buildErrorState(errorMessage, productProvider)
                        else if (filteredProducts.isEmpty)
                          _buildEmptyState(isSearchActive: keyword.isNotEmpty)
                        else
                          ...filteredProducts.map(_buildProductCard),
                        Gap.h12,
                        _buildAddButton(),
                        Gap.h12,
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: BaseColor.karasko,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.coffee_rounded,
                color: BaseColor.white,
                size: 19,
              ),
            ),
            Gap.w10,
            Text(
              'KARASKO ADMIN',
              style: BaseTypography.labelSmall.copyWith(
                color: BaseColor.caramel,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
        Gap.h20,
        Text(
          'Manajemen Produk',
          style: BaseTypography.displaySmall.copyWith(
            fontSize: 27,
            fontWeight: FontWeight.w700,
          ),
        ),
        Gap.h6,
        Text(
          'Kelola katalog Firestore dan pantau ketersediaan produk.',
          style: BaseTypography.bodySmall.copyWith(color: Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _buildProductSummary(List<Product> products) {
    final coffeeCount = _categoryCount(products, 'Coffee');
    final nonCoffeeCount = _categoryCount(products, 'Non-Coffee');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BaseSize.s20),
      decoration: BoxDecoration(
        color: BaseColor.karasko,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: BaseColor.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: BaseColor.white,
                  size: 23,
                ),
              ),
              Gap.w14,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL PRODUK FIRESTORE',
                      style: BaseTypography.labelSmall.copyWith(
                        color: BaseColor.white.withValues(alpha: 0.7),
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Gap.h4,
                    Text(
                      '${products.length} Produk',
                      style: BaseTypography.headlineMedium.copyWith(
                        color: BaseColor.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.cloud_done_rounded,
                color: Color(0xFFD8C09E),
                size: 26,
              ),
            ],
          ),
          Gap.h20,
          Container(height: 1, color: BaseColor.white.withValues(alpha: 0.15)),
          Gap.h14,
          Row(
            children: [
              Expanded(
                child: _SummaryCategory(label: 'Coffee', count: coffeeCount),
              ),
              Expanded(
                child: _SummaryCategory(
                  label: 'Non-Coffee',
                  count: nonCoffeeCount,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: BaseColor.charcoal.withValues(alpha: 0.08)),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (_) => setState(() {}),
        style: BaseTypography.bodyMedium,
        decoration: InputDecoration(
          hintText: 'Cari nama atau deskripsi produk...',
          hintStyle: BaseTypography.bodyMedium.copyWith(
            color: Colors.grey.shade400,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: BaseColor.karasko,
            size: 22,
          ),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 19,
                    color: Colors.grey,
                  ),
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: BaseSize.s16,
            vertical: BaseSize.s16,
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryFilter(
    List<String> categories,
    List<Product> allProducts,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: categories.map((category) {
          final isSelected =
              _selectedCategory.toLowerCase() == category.toLowerCase();
          final count = _categoryCount(allProducts, category);

          return Padding(
            padding: const EdgeInsets.only(right: BaseSize.s8),
            child: ChoiceChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(category),
                  Gap.w6,
                  Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? BaseColor.white.withValues(alpha: 0.8)
                          : BaseColor.charcoal.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
              selected: isSelected,
              onSelected: (_) {
                setState(() {
                  _selectedCategory = category;
                });
              },
              showCheckmark: false,
              selectedColor: BaseColor.karasko,
              backgroundColor: BaseColor.white,
              labelStyle: BaseTypography.labelMedium.copyWith(
                color: isSelected ? BaseColor.white : BaseColor.charcoal,
                fontWeight: FontWeight.w600,
              ),
              side: BorderSide(
                color: isSelected
                    ? BaseColor.karasko
                    : BaseColor.charcoal.withValues(alpha: 0.09),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: BaseSize.s10,
                vertical: BaseSize.s6,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildProductHeading(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          _selectedCategory == 'Semua' ? 'Semua Produk' : _selectedCategory,
          style: BaseTypography.headlineSmall.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: BaseSize.s10,
            vertical: BaseSize.s6,
          ),
          decoration: BoxDecoration(
            color: BaseColor.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count produk',
            style: BaseTypography.labelSmall.copyWith(
              color: BaseColor.charcoal.withValues(alpha: 0.65),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BaseSize.s40),
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Center(
        child: Column(
          children: [
            CircularProgressIndicator(color: BaseColor.karasko),
            Gap.h16,
            Text(
              'Memuat data produk dari Firestore...',
              style: TextStyle(color: BaseColor.charcoal, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message, ProductProvider provider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BaseSize.s24),
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFB44B42).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            color: Color(0xFFB44B42),
            size: 40,
          ),
          Gap.h12,
          Text(
            'Gagal memuat produk dari Firestore',
            style: BaseTypography.titleMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: const Color(0xFFB44B42),
            ),
          ),
          Gap.h6,
          Text(
            message,
            textAlign: TextAlign.center,
            style: BaseTypography.bodySmall.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          Gap.h16,
          ElevatedButton.icon(
            onPressed: () => provider.initRealtimeListener(),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Coba Lagi'),
            style: ElevatedButton.styleFrom(
              backgroundColor: BaseColor.karasko,
              foregroundColor: BaseColor.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Product product) {
    final regularExtra = product.getExtraPriceForSize('regular');
    final largeExtra = product.getExtraPriceForSize('large');

    return Container(
      margin: const EdgeInsets.only(bottom: BaseSize.s12),
      padding: const EdgeInsets.all(BaseSize.s14),
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: BaseColor.charcoal.withValues(alpha: 0.07)),
        boxShadow: [
          BoxShadow(
            color: BaseColor.charcoal.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ProductImageOrIcon(product: product),
          Gap.w14,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BaseTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: BaseColor.charcoal,
                  ),
                ),
                Gap.h4,
                Text(
                  product.category,
                  style: BaseTypography.bodySmall.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
                Gap.h6,
                Text(
                  _formatPrice(product.basePrice),
                  style: BaseTypography.titleMedium.copyWith(
                    color: BaseColor.caramel,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Gap.h6,
                Text(
                  'Ukuran: Regular (+$regularExtra) • Large (+$largeExtra)',
                  style: BaseTypography.labelSmall.copyWith(
                    color: Colors.grey.shade600,
                    fontSize: 10,
                  ),
                ),
                Gap.h8,
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: product.isAvailable
                            ? const Color(0xFF28734F)
                            : const Color(0xFFB44B42),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Gap.w6,
                    Text(
                      product.isAvailable ? 'Tersedia' : 'Tidak Tersedia',
                      style: BaseTypography.labelSmall.copyWith(
                        color: product.isAvailable
                            ? const Color(0xFF28734F)
                            : const Color(0xFFB44B42),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Transform.scale(
                      scale: 0.8,
                      child: Switch.adaptive(
                        value: product.isAvailable,
                        activeTrackColor: BaseColor.karasko,
                        onChanged: (val) => _toggleAvailability(product, val),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Gap.w4,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ProductActionButton(
                icon: Icons.edit_outlined,
                color: BaseColor.caramel,
                tooltip: 'Edit produk',
                onPressed: () => _openEditProduct(product),
              ),
              Gap.h8,
              _ProductActionButton(
                icon: Icons.delete_outline_rounded,
                color: const Color(0xFFB44B42),
                tooltip: 'Hapus produk',
                onPressed: () => _confirmDeleteProduct(product),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({bool isSearchActive = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: BaseSize.s40,
        horizontal: BaseSize.s20,
      ),
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: BaseColor.charcoal.withValues(alpha: 0.07)),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: BaseColor.cream,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 30,
              color: BaseColor.caramel,
            ),
          ),
          Gap.h14,
          Text(
            isSearchActive ? 'Produk tidak ditemukan' : 'Katalog Produk Kosong',
            style: BaseTypography.titleMedium.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Gap.h6,
          Text(
            isSearchActive
                ? 'Coba gunakan kata kunci atau kategori lain.'
                : 'Belum ada produk di Firestore. Klik "Tambah Produk" di bawah untuk menambahkan.',
            textAlign: TextAlign.center,
            style: BaseTypography.bodySmall.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton.icon(
        onPressed: _openAddProduct,
        icon: const Icon(Icons.add_rounded, size: 21),
        label: Text(
          'Tambah Produk ke Firestore',
          style: BaseTypography.labelLarge.copyWith(
            color: BaseColor.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: BaseColor.karasko,
          foregroundColor: BaseColor.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

class _SummaryCategory extends StatelessWidget {
  final String label;
  final int count;

  const _SummaryCategory({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$count',
          style: BaseTypography.titleLarge.copyWith(
            color: BaseColor.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        Gap.h2,
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: BaseTypography.labelSmall.copyWith(
            color: BaseColor.white.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}

class _ProductImageOrIcon extends StatelessWidget {
  final Product product;

  const _ProductImageOrIcon({required this.product});

  @override
  Widget build(BuildContext context) {
    final imageUrl = product.imageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return Container(
        width: 66,
        height: 66,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: const Color(0xFFE8EEE9),
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.network(
          imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildFallbackIcon(),
        ),
      );
    }

    return _buildFallbackIcon();
  }

  Widget _buildFallbackIcon() {
    final Color background;
    final Color foreground;
    final IconData icon;

    final cat = product.category.toLowerCase();
    if (cat.contains('non-coffee') ||
        cat.contains('tea') ||
        cat.contains('matcha')) {
      background = const Color(0xFFE9EFE5);
      foreground = const Color(0xFF55734B);
      icon = Icons.local_drink_rounded;
    } else {
      background = const Color(0xFFE8EEE9);
      foreground = BaseColor.karasko;
      icon = Icons.coffee_rounded;
    }

    return Container(
      width: 66,
      height: 66,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: foreground, size: 30),
    );
  }
}

class _ProductActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onPressed;

  const _ProductActionButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
      icon: Icon(icon, color: color, size: 19),
    );
  }
}
