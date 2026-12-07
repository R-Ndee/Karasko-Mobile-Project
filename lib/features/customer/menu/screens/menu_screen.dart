import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../models/product.dart';
import '../../../../providers/cart_provider.dart';
import '../../../../providers/product_provider.dart';

const _forest = Color(0xFF032217);
const _mint = Color(0xFFC8EAD7);
const _paper = Color(0xFFF8F8F5);
const _muted = Color(0xFF747C77);
const _copper = Color(0xFF9A6034);

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Semua';

  final List<String> _categories = const ['Semua', 'Coffee', 'Non-Coffee'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _getCategoryCount(List<Product> products, String category) {
    if (category.toLowerCase() == 'semua') return products.length;
    return products
        .where((p) => p.category.toLowerCase() == category.toLowerCase())
        .length;
  }

  Future<void> _openProduct(Product product) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _ProductOptionsSheet(
        product: product,
        onAdd:
            (
              size,
              volume,
              extraPrice,
              temperature,
              sugar,
              ice,
              quantity,
              total,
            ) {
              sheetContext.read<CartProvider>().addItem(
                product,
                size: size,
                sizeVolumeMl: volume,
                sizeExtraPrice: extraPrice,
                temperature: temperature,
                sugarLevel: sugar,
                iceLevel: ice,
                quantity: quantity,
              );

              Navigator.pop(sheetContext);

              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      '$quantity ${product.name} ($size) ditambahkan · Rp ${_formatPrice(total)}',
                    ),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: _forest,
                  ),
                );
            },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = context.watch<ProductProvider>();
    final allProducts = productProvider.products;
    final isLoading = productProvider.isLoading && allProducts.isEmpty;
    final errorMessage = productProvider.errorMessage;

    final query = _searchController.text.toLowerCase().trim();
    final filteredProducts = allProducts.where((product) {
      final matchesCategory =
          _selectedCategory.toLowerCase() == 'semua' ||
          product.category.toLowerCase() == _selectedCategory.toLowerCase();

      final matchesQuery =
          query.isEmpty ||
          product.name.toLowerCase().contains(query) ||
          product.description.toLowerCase().contains(query);

      return matchesCategory && matchesQuery;
    }).toList();

    return Scaffold(
      backgroundColor: _paper,
      appBar: AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.95),
        elevation: 1,
        shadowColor: const Color(0xFF032217).withValues(alpha: 0.2),
        titleSpacing: 16,
        title: Row(
          children: [
            const Icon(Icons.coffee_maker, color: _forest, size: 28),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Karasko',
                      style: TextStyle(
                        color: _forest,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _mint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'MANADO',
                        style: TextStyle(
                          color: Color(0xFF022115),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const Row(
                  children: [
                    Icon(Icons.circle, color: Color(0xFF68DBA9), size: 6),
                    SizedBox(width: 4),
                    Text(
                      'Buka • Kedai Terpilih',
                      style: TextStyle(color: Color(0xFF424844), fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PILIHAN SEDUHAN',
                        style: TextStyle(
                          color: _copper,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Katalog Menu',
                        style: TextStyle(
                          color: _forest,
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(bottom: 3),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEEEEA),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.cloud_done_rounded, color: _copper, size: 14),
                      SizedBox(width: 5),
                      Text(
                        'Firestore Realtime',
                        style: TextStyle(
                          fontSize: 10,
                          color: _forest,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFE5E5E0)),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(fontSize: 13, color: _forest),
                decoration: InputDecoration(
                  hintText: 'Cari menu kopi, rasa, atau deskripsi...',
                  hintStyle: const TextStyle(fontSize: 12, color: _muted),
                  prefixIcon: const Icon(Icons.search, size: 20, color: _muted),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear,
                            size: 18,
                            color: _muted,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: _categories.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected =
                    _selectedCategory.toLowerCase() == category.toLowerCase();
                final count = _getCategoryCount(allProducts, category);

                return _CategoryPill(
                  label: category,
                  count: count,
                  selected: isSelected,
                  icon: _getCategoryIcon(category),
                  onTap: () => setState(() => _selectedCategory = category),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: isLoading
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: _forest),
                        SizedBox(height: 14),
                        Text(
                          'Memuat menu dari Firestore...',
                          style: TextStyle(color: _muted, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                : errorMessage != null && allProducts.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            size: 48,
                            color: _copper,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Gagal Memuat Menu',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _forest,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            errorMessage,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: _muted, fontSize: 12),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () =>
                                productProvider.initRealtimeListener(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _forest,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                : filteredProducts.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: const BoxDecoration(
                              color: Color(0xFFECECE8),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.coffee_outlined,
                              size: 30,
                              color: _muted,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            query.isNotEmpty
                                ? 'Menu "$query" Tidak Ditemukan'
                                : 'Belum Ada Menu di Kategori Ini',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _forest,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Silakan cek kembali kata kunci atau pilih kategori lain.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
                    itemCount: filteredProducts.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.73,
                        ),
                    itemBuilder: (context, index) => _ProductCard(
                      product: filteredProducts[index],
                      onTap: () => _openProduct(filteredProducts[index]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    final cat = category.toLowerCase();
    if (cat == 'semua') return Icons.grid_view_rounded;
    if (cat.contains('non-coffee') ||
        cat.contains('tea') ||
        cat.contains('matcha')) {
      return Icons.local_drink_rounded;
    }
    return Icons.coffee;
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _forest : const Color(0xFFF0F0ED),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(icon, size: 15, color: selected ? Colors.white : _muted),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : _forest,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 21,
                height: 19,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF1A382B)
                      : const Color(0xFFE5E5E1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: selected ? _mint : _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isAvailable = product.isAvailable;

    final cat = product.category.toLowerCase();
    final Color cardColor;
    final IconData iconData;

    if (cat.contains('non-coffee') ||
        cat.contains('tea') ||
        cat.contains('matcha')) {
      cardColor = const Color(0xFFC8D6B8);
      iconData = Icons.local_drink_rounded;
    } else {
      cardColor = const Color(0xFFD8B598);
      iconData = Icons.local_cafe;
    }

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          opacity: isAvailable ? 1.0 : 0.65,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        right: -18,
                        top: -22,
                        child: Icon(
                          Icons.circle,
                          size: 104,
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      if (product.imageUrl != null &&
                          product.imageUrl!.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Image.network(
                            product.imageUrl!,
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              iconData,
                              size: 65,
                              color: _forest.withValues(alpha: 0.76),
                            ),
                          ),
                        )
                      else
                        Icon(
                          iconData,
                          size: 65,
                          color: _forest.withValues(alpha: 0.76),
                        ),
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            product.category.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 8,
                              color: _forest,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      if (!isAvailable)
                        Container(
                          width: double.infinity,
                          height: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFB44B42),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'HABIS',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _forest,
                        fontSize: 12,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Rp ${_formatPrice(product.basePrice)}',
                          style: const TextStyle(
                            color: _copper,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (!isAvailable)
                          const Text(
                            'Tidak Tersedia',
                            style: TextStyle(
                              color: Color(0xFFB44B42),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductOptionsSheet extends StatefulWidget {
  const _ProductOptionsSheet({required this.product, required this.onAdd});

  final Product product;

  final void Function(
    String size,
    int volume,
    int extraPrice,
    String temperature,
    String sugar,
    String ice,
    int quantity,
    int total,
  )
  onAdd;

  @override
  State<_ProductOptionsSheet> createState() => _ProductOptionsSheetState();
}

class _ProductOptionsSheetState extends State<_ProductOptionsSheet> {
  static const _sizes = ['Regular', 'Large'];
  static const _sizeLabels = ['350 ml', '480 ml'];
  static const _sizeVolumes = [350, 480];

  var _selectedSize = 0;
  var _isIced = true;
  var _sugar = 'Less Sugar';
  var _ice = 'Normal Ice';
  var _quantity = 1;

  List<int> get _priceAdditions => [
    widget.product.getExtraPriceForSize('regular'),
    widget.product.getExtraPriceForSize('large'),
  ];

  int get _unitPrice =>
      widget.product.basePrice + _priceAdditions[_selectedSize];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isAvailable = widget.product.isAvailable;
    final priceAdditions = _priceAdditions;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: _paper,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(18, 10, 18, 16 + bottomInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8D8D3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8B598),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child:
                        widget.product.imageUrl != null &&
                            widget.product.imageUrl!.isNotEmpty
                        ? Image.network(
                            widget.product.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(
                                  Icons.local_cafe,
                                  size: 34,
                                  color: _forest,
                                ),
                          )
                        : const Icon(
                            Icons.local_cafe,
                            size: 34,
                            color: _forest,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.local_fire_department,
                              size: 13,
                              color: _copper,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              widget.product.category.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 9,
                                color: _copper,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.product.name,
                          style: const TextStyle(
                            color: _forest,
                            fontSize: 16,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (widget.product.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            widget.product.description,
                            style: const TextStyle(color: _muted, fontSize: 10),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (!isAvailable) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBEBEA),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFB44B42).withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Color(0xFFB44B42),
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Menu ini sedang tidak tersedia (habis). Kamu tidak dapat menambahkannya ke keranjang saat ini.',
                          style: TextStyle(
                            color: Color(0xFFB44B42),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              const _SectionHeading(
                title: 'Pilih Ukuran Cup',
                requiredLabel: '*Wajib',
              ),
              const SizedBox(height: 8),
              Row(
                children: List.generate(_sizes.length, (index) {
                  final selected = _selectedSize == index;
                  final extra = priceAdditions[index];

                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: index == _sizes.length - 1 ? 0 : 7,
                      ),
                      child: _ChoiceTile(
                        selected: selected,
                        onTap: () => setState(() => _selectedSize = index),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.local_cafe_outlined,
                              color: selected ? Colors.white : _forest,
                              size: 19,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _sizes[index],
                              style: TextStyle(
                                color: selected ? Colors.white : _forest,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _sizeLabels[index],
                              style: TextStyle(
                                color: selected ? _mint : _muted,
                                fontSize: 9,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Rp ${_formatPrice(widget.product.basePrice + extra)}',
                              style: TextStyle(
                                color: selected ? _mint : _copper,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              const _SectionHeading(
                title: 'Suhu Penyajian',
                trailing: 'Bebas Biaya',
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: _OptionButton(
                      label: 'Ice (Dingin)',
                      icon: Icons.ac_unit,
                      selected: _isIced,
                      onTap: () => setState(() => _isIced = true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _OptionButton(
                      label: 'Hot (Hangat)',
                      icon: Icons.local_fire_department_outlined,
                      selected: !_isIced,
                      onTap: () => setState(() => _isIced = false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _OptionGroup(
                      title: 'Tingkat Gula',
                      options: const ['Normal Sugar', 'Less Sugar', 'No Sugar'],
                      selected: _sugar,
                      onSelect: (value) => setState(() => _sugar = value),
                    ),
                  ),
                  if (_isIced) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: _OptionGroup(
                        title: 'Tingkat Es',
                        options: const ['Normal Ice', 'Less Ice'],
                        selected: _ice,
                        onSelect: (value) => setState(() => _ice = value),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F0EC),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.verified_outlined, color: _copper, size: 17),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Standard Karasko Quality\nRacikan original menjaga profil seduh murni tanpa sirup atau pemanis berbayar tambahan.',
                        style: TextStyle(
                          color: _forest,
                          fontSize: 10,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'JUMLAH PESANAN',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Rp ${_formatPrice(_unitPrice * _quantity)}',
                          style: const TextStyle(
                            color: _forest,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xFFE4E4DF)),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        _QuantityButton(
                          icon: Icons.remove,
                          onTap: isAvailable && _quantity > 1
                              ? () => setState(() => _quantity--)
                              : null,
                        ),
                        SizedBox(
                          width: 28,
                          child: Text(
                            '$_quantity',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _forest,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _QuantityButton(
                          icon: Icons.add,
                          filled: true,
                          onTap: isAvailable
                              ? () => setState(() => _quantity++)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: isAvailable
                      ? () => widget.onAdd(
                          _sizes[_selectedSize],
                          _sizeVolumes[_selectedSize],
                          priceAdditions[_selectedSize],
                          _isIced ? 'Iced' : 'Hot',
                          _sugar,
                          _isIced ? _ice : 'No Ice',
                          _quantity,
                          _unitPrice * _quantity,
                        )
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: _forest,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFD6D8D5),
                    disabledForegroundColor: const Color(0xFF8A908C),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  icon: Icon(
                    isAvailable ? Icons.shopping_bag_outlined : Icons.block,
                    size: 18,
                  ),
                  label: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isAvailable
                            ? 'Tambah ke Keranjang'
                            : 'Produk Tidak Tersedia',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (isAvailable)
                        Text(
                          'Rp ${_formatPrice(_unitPrice * _quantity)}',
                          style: const TextStyle(
                            color: _mint,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    this.requiredLabel,
    this.trailing,
  });

  final String title;
  final String? requiredLabel;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _forest,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (requiredLabel != null) ...[
          const SizedBox(width: 5),
          Text(
            requiredLabel!,
            style: const TextStyle(
              color: Colors.red,
              fontSize: 9,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const Spacer(),
        if (trailing != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _forest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              trailing!,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 8,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _forest : const Color(0xFFF0F0EC),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(height: 102, child: Center(child: child)),
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _forest : const Color(0xFFF0F0EC),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 36,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: selected ? _mint : _copper),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : _forest,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionGroup extends StatelessWidget {
  const _OptionGroup({
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final String title;
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _forest,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        for (final option in options) ...[
          Material(
            color: selected == option ? _forest : const Color(0xFFF0F0EC),
            borderRadius: BorderRadius.circular(7),
            child: InkWell(
              onTap: () => onSelect(option),
              borderRadius: BorderRadius.circular(7),
              child: SizedBox(
                height: 29,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          option,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selected == option ? Colors.white : _forest,
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (selected == option)
                        const Icon(
                          Icons.check_circle_outline,
                          color: _mint,
                          size: 12,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (option != options.last) const SizedBox(height: 5),
        ],
      ],
    );
  }
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      iconSize: 17,
      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
      style: IconButton.styleFrom(
        backgroundColor: filled ? _forest : Colors.white,
        foregroundColor: filled ? Colors.white : _muted,
        disabledForegroundColor: const Color(0xFFD0D0CB),
      ),
      icon: Icon(icon),
    );
  }
}

String _formatPrice(int price) => price.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => '.',
);
