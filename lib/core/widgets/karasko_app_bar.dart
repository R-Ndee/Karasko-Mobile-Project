import 'package:flutter/material.dart';

/// AppBar bersama untuk halaman Beranda dan Menu customer.
///
/// Menjaga identitas visual (logo, badge outlet, status buka) tetap konsisten
/// di kedua halaman. Perbedaan fungsi antar halaman tetap dapat ditambahkan
/// melalui [actions] tanpa menduplikasi struktur AppBar.
class KaraskoAppBar extends StatelessWidget implements PreferredSizeWidget {
  const KaraskoAppBar({super.key, this.actions, this.toolbarHeight = 64});

  static const Color _forest = Color(0xFF032217);
  static const Color _mint = Color(0xFFC8EAD7);

  final List<Widget>? actions;
  final double toolbarHeight;

  @override
  Size get preferredSize => Size.fromHeight(toolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: toolbarHeight,
      automaticallyImplyLeading: false,
      backgroundColor: Colors.white.withValues(alpha: 0.95),
      foregroundColor: _forest,
      elevation: 1,
      shadowColor: _forest.withValues(alpha: 0.2),
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleSpacing: 16,
      title: Row(
        children: [
          const Icon(Icons.coffee_maker, color: _forest, size: 28),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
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
                const SizedBox(height: 2),
                const Row(
                  children: [
                    Icon(Icons.circle, color: Color(0xFF68DBA9), size: 6),
                    SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Buka • Kedai Terpilih',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFF424844),
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      actions: actions,
    );
  }
}
