import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/app_exit_guard.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/order_provider.dart';
import '../home/screens/home_screen.dart';
import '../profile/screens/profile_screen.dart';
import '../menu/screens/menu_screen.dart';
import '../cart/screens/cart_screen.dart';
import '../orders/screens/active_order_screen.dart';

class CustomerNavigation extends StatefulWidget {
  final int initialIndex;

  /// True saat halaman ini dibuka dari dashboard admin. Halaman admin tetap
  /// berada di stack dan tombol kembali ke admin ditampilkan.
  final bool fromAdmin;

  const CustomerNavigation({
    super.key,
    this.initialIndex = 0,
    this.fromAdmin = false,
  });

  @override
  State<CustomerNavigation> createState() => _CustomerNavigationState();
}

class _CustomerNavigationState extends State<CustomerNavigation> {
  late int _selectedIndex;
  late final OrderProvider _orderProvider;
  final ValueNotifier<int> _historyRequest = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _orderProvider = context.read<OrderProvider>();

    _selectedIndex = widget.initialIndex >= 0 && widget.initialIndex < 5
        ? widget.initialIndex
        : 0;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final user = context.read<AuthProvider>().user;
        if (user != null) {
          // Preview dari admin tetap memakai UID yang sedang login, bukan
          // seluruh pesanan admin. Saat preview ditutup, stream admin
          // dipulihkan agar dashboard kembali realtime.
          _orderProvider.initCustomerOrders(user.uid);
        }
      }
    });
  }

  void _onItemTapped(int index) {
    if (index < 0 || index >= 5) return;

    setState(() {
      _selectedIndex = index;
    });
  }

  void _openOrderHistory() {
    setState(() {
      _selectedIndex = 3;
    });
    _historyRequest.value++;
  }

  late final List<Widget> _pages = [
    HomeScreen(showBottomNav: false, onNavigate: _onItemTapped),
    const MenuScreen(),
    const CartScreen(),
    ActiveOrderScreen(historyRequest: _historyRequest),
    ProfileScreen(onOpenOrderHistory: _openOrderHistory),
  ];

  @override
  void dispose() {
    _historyRequest.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      body: Column(
        children: [
          if (widget.fromAdmin) const _AdminReturnBar(),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: widget.fromAdmin,
              child: IndexedStack(index: _selectedIndex, children: _pages),
            ),
          ),
        ],
      ),
      bottomNavigationBar: CustomerBottomNavBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );

    if (widget.fromAdmin) {
      // Back dari preview kembali ke admin dan memulihkan stream pesanan admin.
      return PopScope(
        canPop: true,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) _orderProvider.initAdminOrders();
        },
        child: scaffold,
      );
    }

    // Halaman root customer memakai guard keluar.
    return AppExitGuard(child: scaffold);
  }
}

class _AdminReturnBar extends StatelessWidget {
  const _AdminReturnBar();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF032217),
      child: SafeArea(
        bottom: false,
        child: InkWell(
          onTap: () => Navigator.maybePop(context),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.arrow_back_rounded, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text(
                  'Kembali ke Admin',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CustomerBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;

  const CustomerBottomNavBar({super.key, this.currentIndex = 0, this.onTap});

  @override
  Widget build(BuildContext context) {
    final totalItems = context.watch<CartProvider>().totalItems;

    return Container(
      decoration: const BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Color(0x0F1A382B),
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            color: const Color(0xE6FFFFFF),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 80,
                child: BottomNavigationBar(
                  type: BottomNavigationBarType.fixed,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  currentIndex: currentIndex,
                  onTap: onTap,
                  selectedItemColor: const Color(0xFF032217),
                  unselectedItemColor: const Color(0xFF727974),
                  selectedFontSize: 11,
                  unselectedFontSize: 11,
                  selectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                  showUnselectedLabels: true,
                  items: [
                    const BottomNavigationBarItem(
                      icon: Icon(Icons.local_cafe_outlined),
                      activeIcon: Icon(Icons.local_cafe),
                      label: 'Beranda',
                    ),
                    const BottomNavigationBarItem(
                      icon: Icon(Icons.grid_view_rounded),
                      activeIcon: Icon(Icons.grid_view_rounded),
                      label: 'Menu',
                    ),
                    BottomNavigationBarItem(
                      icon: _buildCartIcon(totalItems),
                      activeIcon: _buildCartIcon(totalItems, active: true),
                      label: 'Keranjang',
                    ),
                    const BottomNavigationBarItem(
                      icon: Icon(Icons.pending_actions_outlined),
                      activeIcon: Icon(Icons.pending_actions),
                      label: 'Pesanan',
                    ),
                    const BottomNavigationBarItem(
                      icon: Icon(Icons.person_outline),
                      activeIcon: Icon(Icons.person),
                      label: 'Profil',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCartIcon(int totalItems, {bool active = false}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(active ? Icons.shopping_bag : Icons.shopping_bag_outlined),
        if (totalItems > 0)
          Positioned(
            right: -8,
            top: -6,
            child: Container(
              padding: const EdgeInsets.all(2),
              constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
              decoration: const BoxDecoration(
                color: Color(0xFF845326),
                shape: BoxShape.circle,
              ),
              child: Text(
                totalItems > 99 ? '99+' : '$totalItems',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
