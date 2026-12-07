import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/themes/color_constants.dart';
import '../../../../core/constants/themes/size_constants.dart';
import '../../../../core/constants/themes/typography_constants.dart';
import '../../../../core/widgets/app_exit_guard.dart';
import '../../../../models/order_model.dart';
import '../../../../providers/auth_provider.dart';
import '../../../../providers/cart_provider.dart';
import '../../../../providers/order_provider.dart';
import '../../../../providers/product_provider.dart';
import '../../../auth/screens/login_screen.dart';
import '../../../customer/navigation/customer_navigation.dart';
import '../../orders/screens/admin_order_list_screen.dart';
import '../../products/screens/admin_product_list_screen.dart';
import '../models/dashboard_metrics.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<OrderProvider>().initAdminOrders();
    });
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _navigateToOrders() {
    setState(() {
      _selectedIndex = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _DashboardContent(onViewAllOrders: _navigateToOrders),
      const AdminProductListScreen(),
      const AdminOrderListScreen(),
      const _AdminProfilePlaceholder(),
    ];
    return AppExitGuard(
      child: Scaffold(
        backgroundColor: BaseColor.cream,
        body: IndexedStack(index: _selectedIndex, children: pages),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          backgroundColor: BaseColor.white,
          selectedItemColor: BaseColor.karasko,
          unselectedItemColor: Colors.grey.shade500,
          selectedLabelStyle: BaseTypography.labelSmall.copyWith(
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: BaseTypography.labelSmall,
          type: BottomNavigationBarType.fixed,
          elevation: 8,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined),
              activeIcon: Icon(Icons.inventory_2),
              label: 'Produk',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'Pesanan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({this.onViewAllOrders});

  final VoidCallback? onViewAllOrders;

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();
    final productProvider = context.watch<ProductProvider>();
    final metrics = DashboardMetrics.fromOrders(orderProvider.orders);

    final errors = <String>[
      if (orderProvider.errorMessage != null) orderProvider.errorMessage!,
      if (productProvider.errorMessage != null) productProvider.errorMessage!,
    ];
    final isLoading =
        orderProvider.isLoading &&
        orderProvider.orders.isEmpty &&
        errors.isEmpty;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          BaseSize.s20,
          BaseSize.s20,
          BaseSize.s20,
          BaseSize.s32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            if (errors.isNotEmpty) ...[
              Gap.h16,
              _ErrorBanner(
                messages: errors,
                onRetry: () {
                  context.read<OrderProvider>().initAdminOrders();
                  context.read<ProductProvider>().initRealtimeListener();
                },
              ),
            ],
            Gap.h24,
            if (isLoading)
              const _LoadingCard()
            else ...[
              _RevenueCard(
                totalRevenue: metrics.totalRevenue,
                completedOrders: metrics.completedOrders,
              ),
              Gap.h28,
              Text('Ringkasan Bisnis', style: BaseTypography.headlineSmall),
              Gap.h6,
              Text(
                'Gambaran singkat performa tokomu',
                style: BaseTypography.bodySmall.copyWith(
                  color: Colors.grey.shade600,
                ),
              ),
              Gap.h16,
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _StatisticCard(
                      title: 'Total Pesanan',
                      value: '${metrics.totalOrders}',
                      icon: Icons.shopping_bag_outlined,
                      description: '${metrics.completedOrders} selesai',
                    ),
                  ),
                  Gap.w12,
                  Expanded(
                    child: _StatisticCard(
                      title: 'Total Produk',
                      value: productProvider.isLoading
                          ? '...'
                          : '${productProvider.products.length}',
                      icon: Icons.inventory_2_outlined,
                      description: 'Produk di koleksi',
                    ),
                  ),
                ],
              ),
              Gap.h24,
              if (metrics.totalOrders == 0)
                const _EmptyOrdersCard()
              else ...[
                _SalesChartCard(sales: metrics.weeklySales),
                Gap.h28,
                _RecentOrdersSection(
                  orders: metrics.recentOrders,
                  onViewAll: onViewAllOrders,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'KARASKO ADMIN',
                style: BaseTypography.labelSmall.copyWith(
                  color: BaseColor.caramel,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
              Gap.h6,
              Text(
                'Selamat datang, Admin',
                style: BaseTypography.headlineMedium,
              ),
              Gap.h4,
              Text(
                'Pantau perkembangan tokomu hari ini.',
                style: BaseTypography.bodySmall.copyWith(
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: BaseColor.karasko,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.notifications_none_rounded,
            color: BaseColor.white,
            size: 22,
          ),
        ),
      ],
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BaseSize.s24),
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: BaseColor.charcoal.withValues(alpha: 0.07)),
      ),
      child: const Column(
        children: [
          CircularProgressIndicator(color: BaseColor.karasko),
          SizedBox(height: 14),
          Text('Memuat data dashboard...'),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.messages, required this.onRetry});

  final List<String> messages;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BaseSize.s16),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF1B7B2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Data dashboard gagal dimuat',
            style: BaseTypography.titleSmall.copyWith(
              color: const Color(0xFF8C2F28),
              fontWeight: FontWeight.w700,
            ),
          ),
          Gap.h6,
          Text(
            messages.join('\n'),
            style: BaseTypography.bodySmall.copyWith(
              color: const Color(0xFF8C2F28),
            ),
          ),
          Gap.h8,
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}

class _EmptyOrdersCard extends StatelessWidget {
  const _EmptyOrdersCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BaseSize.s24),
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: BaseColor.charcoal.withValues(alpha: 0.07)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 42,
            color: BaseColor.caramel,
          ),
          Gap.h12,
          Text(
            'Belum ada pesanan',
            style: BaseTypography.titleSmall.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Gap.h4,
          Text(
            'Data penjualan akan muncul setelah pesanan masuk.',
            textAlign: TextAlign.center,
            style: BaseTypography.bodySmall.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}

class _RevenueCard extends StatelessWidget {
  const _RevenueCard({
    required this.totalRevenue,
    required this.completedOrders,
  });

  final int totalRevenue;
  final int completedOrders;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BaseSize.s20),
      decoration: BoxDecoration(
        color: BaseColor.karasko,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TOTAL PENDAPATAN',
                style: BaseTypography.labelSmall.copyWith(
                  color: BaseColor.white.withValues(alpha: 0.75),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 19,
                color: BaseColor.white.withValues(alpha: 0.7),
              ),
            ],
          ),
          Gap.h12,
          Text(
            _formatRupiah(totalRevenue),
            style: BaseTypography.displaySmall.copyWith(
              color: BaseColor.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          Gap.h12,
          Row(
            children: [
              const Icon(
                Icons.receipt_long_outlined,
                color: Color(0xFFB9E0C2),
                size: 17,
              ),
              Gap.w6,
              Flexible(
                child: Text(
                  'Dari $completedOrders pesanan selesai',
                  style: BaseTypography.bodySmall.copyWith(
                    color: const Color(0xFFB9E0C2),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatisticCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final String description;

  const _StatisticCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(BaseSize.s16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: BaseColor.cream,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: BaseColor.caramel, size: 21),
          ),
          Gap.h14,
          Text(
            value,
            style: BaseTypography.displaySmall.copyWith(
              fontSize: 25,
              fontWeight: FontWeight.w700,
            ),
          ),
          Gap.h4,
          Text(
            title,
            style: BaseTypography.titleSmall.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          Gap.h4,
          Text(
            description,
            style: BaseTypography.bodySmall.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SalesChartCard extends StatelessWidget {
  const _SalesChartCard({required this.sales});

  final List<DailySales> sales;

  static const List<String> _dayNames = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  @override
  Widget build(BuildContext context) {
    var maxRevenue = 0;
    for (final day in sales) {
      if (day.revenue > maxRevenue) maxRevenue = day.revenue;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BaseSize.s16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Penjualan Mingguan', style: BaseTypography.headlineSmall),
          Gap.h4,
          Text(
            'Pendapatan pesanan selesai, 7 hari terakhir',
            style: BaseTypography.bodySmall.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          Gap.h24,
          SizedBox(
            height: 165,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: List.generate(sales.length, (index) {
                final day = sales[index];
                final isHighest = maxRevenue > 0 && day.revenue == maxRevenue;
                final heightFactor = maxRevenue == 0
                    ? 0.03
                    : (day.revenue / maxRevenue).clamp(0.03, 1.0);

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      children: [
                        Text(
                          _compactRupiah(day.revenue),
                          style: BaseTypography.labelSmall.copyWith(
                            color: isHighest
                                ? BaseColor.karasko
                                : Colors.grey.shade600,
                            fontWeight: isHighest
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        Gap.h8,
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: heightFactor,
                              widthFactor: 0.72,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isHighest
                                      ? BaseColor.karasko
                                      : BaseColor.karasko.withValues(
                                          alpha: 0.22,
                                        ),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(7),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Gap.h8,
                        Text(
                          _dayNames[day.date.weekday - 1],
                          style: BaseTypography.labelSmall.copyWith(
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentOrdersSection extends StatelessWidget {
  const _RecentOrdersSection({required this.orders, this.onViewAll});

  final List<OrderModel> orders;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Pesanan Terbaru', style: BaseTypography.headlineSmall),
            TextButton(
              onPressed: onViewAll,
              style: TextButton.styleFrom(
                foregroundColor: BaseColor.caramel,
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              child: Text(
                'Lihat semua',
                style: BaseTypography.labelMedium.copyWith(
                  color: BaseColor.caramel,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        Gap.h8,
        if (orders.isEmpty)
          Text(
            'Belum ada pesanan terbaru.',
            style: BaseTypography.bodySmall.copyWith(
              color: Colors.grey.shade600,
            ),
          )
        else
          for (var i = 0; i < orders.length; i++) ...[
            if (i > 0) Gap.h10,
            _OrderRow(order: orders[i]),
          ],
      ],
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(order.status);
    final quantity = order.items.fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );

    return Container(
      padding: const EdgeInsets.all(BaseSize.s16),
      decoration: BoxDecoration(
        color: BaseColor.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BaseColor.charcoal.withValues(alpha: 0.07)),
        boxShadow: [
          BoxShadow(
            color: BaseColor.charcoal.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: BaseColor.cream,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              color: BaseColor.karasko,
              size: 21,
            ),
          ),
          Gap.w12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '#${order.id}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BaseTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Gap.h4,
                Text(
                  '$quantity item • ${_formatDate(order.createdAt)}',
                  style: BaseTypography.bodySmall.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Gap.w8,
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatRupiah(order.totalPrice),
                style: BaseTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Gap.h6,
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BaseSize.s10,
                  vertical: BaseSize.s4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  order.status,
                  style: BaseTypography.labelSmall.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Color _statusColor(String status) {
  switch (status.trim().toLowerCase()) {
    case 'selesai':
      return const Color(0xFF28734F);
    case 'siap ambil':
      return const Color(0xFF2F6F8C);
    case 'disiapkan':
      return BaseColor.caramel;
    case 'dibatalkan':
      return const Color(0xFFB34B43);
    default:
      return const Color(0xFFB7791F);
  }
}

String _formatRupiah(int value) {
  final negative = value < 0;
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${negative ? '-' : ''}Rp $buffer';
}

String _compactRupiah(int value) {
  if (value >= 1000000) {
    final millions = value / 1000000;
    return '${millions.toStringAsFixed(millions >= 10 ? 0 : 1)}jt';
  }
  if (value >= 1000) return '${(value / 1000).round()}rb';
  return '$value';
}

String _formatDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final local = date.toLocal();
  return '${local.day} ${months[local.month - 1]}';
}

class _AdminProfilePlaceholder extends StatelessWidget {
  const _AdminProfilePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BaseColor.cream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 1,
        shadowColor: BaseColor.karasko.withValues(alpha: 0.12),
        title: Text(
          'Profil Admin',
          style: BaseTypography.headlineSmall.copyWith(
            fontWeight: FontWeight.w800,
            color: BaseColor.karasko,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(BaseSize.s24),
          child: Column(
            children: [
              const SizedBox(height: 20),
              CircleAvatar(
                radius: 46,
                backgroundColor: BaseColor.karasko.withValues(alpha: 0.1),
                child: const Icon(
                  Icons.admin_panel_settings,
                  size: 50,
                  color: BaseColor.karasko,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Administrator Karasko',
                style: BaseTypography.headlineMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.watch<AuthProvider>().user?.email ??
                    'Email belum tersedia',
                style: BaseTypography.bodyMedium.copyWith(
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 36),
              Container(
                decoration: BoxDecoration(
                  color: BaseColor.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: BaseColor.charcoal.withValues(alpha: 0.07),
                  ),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.storefront_outlined,
                        color: BaseColor.karasko,
                      ),
                      title: Text(
                        'Beralih ke Tampilan Pelanggan',
                        style: BaseTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        'Buka mode pelanggan untuk memesan kopi',
                        style: BaseTypography.bodySmall.copyWith(
                          color: Colors.grey.shade600,
                        ),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        // Push (bukan pushAndRemoveUntil) agar halaman admin
                        // tetap berada di stack. Back dari mode pelanggan akan
                        // kembali ke admin tanpa login ulang.
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const CustomerNavigation(fromAdmin: true),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.logout,
                        color: Color(0xFFB34B43),
                      ),
                      title: Text(
                        'Keluar',
                        style: BaseTypography.titleSmall.copyWith(
                          color: const Color(0xFFB34B43),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (dialogContext) {
                            var isConfirming = false;
                            return StatefulBuilder(
                              builder: (context, setState) {
                                return AlertDialog(
                                  backgroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  title: const Text(
                                    'Keluar',
                                    style: TextStyle(
                                      color: Color(0xFF032217),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  content: const Text(
                                    'Apakah Anda yakin ingin keluar dari akun?',
                                    style: TextStyle(color: Color(0xFF424844)),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: isConfirming
                                          ? null
                                          : () => Navigator.pop(
                                              dialogContext,
                                              false,
                                            ),
                                      child: const Text(
                                        'Batal',
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                    ),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFFB34B43,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                      ),
                                      onPressed: isConfirming
                                          ? null
                                          : () {
                                              setState(
                                                () => isConfirming = true,
                                              );
                                              Navigator.pop(
                                                dialogContext,
                                                true,
                                              );
                                            },
                                      child: isConfirming
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Text(
                                              'Keluar',
                                              style: TextStyle(
                                                color: Colors.white,
                                              ),
                                            ),
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                        );

                        if (confirmed != true || !context.mounted) return;

                        context.read<OrderProvider>().clearOrders();
                        context.read<CartProvider>().clearCart();
                        await context.read<AuthProvider>().signOut();
                        if (!context.mounted) return;
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                          (route) => false,
                        );
                      },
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
