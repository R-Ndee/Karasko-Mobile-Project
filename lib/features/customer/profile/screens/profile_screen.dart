import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../providers/auth_provider.dart';
import '../../../../providers/cart_provider.dart';
import '../../../../providers/order_provider.dart';
import '../../../auth/screens/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onOpenOrderHistory;

  const ProfileScreen({super.key, this.onOpenOrderHistory});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Controller untuk menangani input teks saat mengedit nama
  final TextEditingController _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool _isSavingName = false;

  // Fungsi untuk memunculkan Dialog (Popup) Edit Nama
  void _showEditNameDialog() {
    final authProvider = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    _nameController.text = authProvider.user?.name ?? '';

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            "Edit Nama",
            style: TextStyle(
              color: Color(0xFF032217),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: TextField(
            controller: _nameController,
            cursorColor: const Color(0xFF032217),
            decoration: const InputDecoration(
              hintText: "Masukkan nama baru",
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF032217), width: 2),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _isSavingName
                  ? null
                  : () => Navigator.pop(dialogContext),
              child: const Text("Batal", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF032217),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: _isSavingName
                  ? null
                  : () async {
                      final newName = _nameController.text.trim();
                      if (newName.length < 3) {
                        messenger
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(
                              content: Text('Nama minimal 3 karakter.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        return;
                      }

                      setState(() => _isSavingName = true);
                      final success = await authProvider.updateName(newName);
                      if (!mounted) return;
                      setState(() => _isSavingName = false);

                      if (success) {
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }
                        messenger
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(
                              content: Text('Nama berhasil diperbarui.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                      } else {
                        messenger
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                authProvider.errorMessage ??
                                    'Gagal memperbarui nama.',
                              ),
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: const Color(0xFFB3261E),
                            ),
                          );
                      }
                    },
              child: _isSavingName
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text("Simpan", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleLogout() async {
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
                      : () => Navigator.pop(dialogContext, false),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB34B43),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: isConfirming
                      ? null
                      : () {
                          setState(() => isConfirming = true);
                          Navigator.pop(dialogContext, true);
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
                          style: TextStyle(color: Colors.white),
                        ),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) return;

    // Clear all provider state before signing out
    context.read<CartProvider>().clearCart();
    context.read<OrderProvider>().clearOrders();
    await context.read<AuthProvider>().signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // Widget Helper untuk Kolom Statistik (Orders, Reviews, Favourites)
  Widget _buildStatColumn(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF032217),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  // Widget Helper untuk List Menu dengan Subtitle
  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    Color? iconColor,
    Color? titleColor,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      leading: Icon(
        icon,
        color: iconColor ?? const Color(0xFF032217),
        size: 26,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: titleColor ?? const Color(0xFF032217),
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: Colors.grey, fontSize: 12),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        size: 14,
        color: Colors.grey,
      ),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final user = authProvider.user;
        final userName = user?.name ?? 'Pengguna';
        final userEmail = user?.email ?? '';

        return Scaffold(
          backgroundColor: const Color(0xFFFAFAFA),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER STACK (Cover Photo + Avatar overlapping)
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Cover Photo
                    Container(
                      height: 160,
                      width: double.infinity,
                      color: const Color(0xFF8B5A2B).withValues(alpha: 0.8),
                    ),
                    // Tombol Back & Settings di atas cover
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            IconButton(
                              onPressed: () {},
                              icon: const Icon(
                                Icons.settings_outlined,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Profile avatar
                    Positioned(
                      bottom: -40,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                          ),
                          child: CircleAvatar(
                            radius: 44,
                            backgroundColor: const Color(0xFF032217),
                            child: Text(
                              userName.isNotEmpty
                                  ? userName[0].toUpperCase()
                                  : 'U',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 56),

                // Name & email
                Center(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            userName,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF032217),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _showEditNameDialog,
                            child: const Icon(
                              Icons.edit,
                              size: 18,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        userEmail,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Statistik Row
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 32),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatColumn('0', 'Orders'),
                      Container(height: 30, width: 1, color: Colors.grey[200]),
                      _buildStatColumn('0', 'Reviews'),
                      Container(height: 30, width: 1, color: Colors.grey[200]),
                      _buildStatColumn('0', 'Favourites'),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Menu items
                _buildMenuItem(
                  icon: Icons.receipt_long_outlined,
                  title: 'Riwayat Pesanan',
                  subtitle: 'Lihat semua pesanan sebelumnya',
                  onTap: widget.onOpenOrderHistory,
                ),
                _buildMenuItem(
                  icon: Icons.notifications_outlined,
                  title: 'Notifikasi',
                  subtitle: 'Atur preferensi notifikasi',
                ),
                _buildMenuItem(
                  icon: Icons.help_outline,
                  title: 'Bantuan & Dukungan',
                  subtitle: 'FAQ dan hubungi kami',
                ),

                const Divider(height: 1, indent: 24, endIndent: 24),

                // Logout button
                _buildMenuItem(
                  icon: Icons.logout,
                  title: 'Keluar',
                  subtitle: 'Keluar dari akun Anda',
                  iconColor: const Color(0xFFB34B43),
                  titleColor: const Color(0xFFB34B43),
                  onTap: _handleLogout,
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }
}
