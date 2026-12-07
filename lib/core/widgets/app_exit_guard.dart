import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Membungkus halaman root aplikasi agar tombol Back Android menampilkan
/// dialog konfirmasi keluar, bukan langsung menutup aplikasi.
///
/// Halaman turunan yang di-push di atas root tetap ditangani oleh navigator
/// secara normal karena route tersebut berada di atas [AppExitGuard].
class AppExitGuard extends StatefulWidget {
  const AppExitGuard({super.key, required this.child});

  final Widget child;

  @override
  State<AppExitGuard> createState() => _AppExitGuardState();
}

class _AppExitGuardState extends State<AppExitGuard> {
  bool _isDialogOpen = false;

  Future<void> _handlePop(bool didPop, Object? result) async {
    if (didPop || _isDialogOpen) return;

    _isDialogOpen = true;
    final shouldExit = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Keluar Aplikasi',
            style: TextStyle(
              color: Color(0xFF032217),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Apakah Anda ingin keluar dari aplikasi?',
            style: TextStyle(color: Color(0xFF424844)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF032217),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('OK', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );

    _isDialogOpen = false;

    if (shouldExit == true) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _handlePop,
      child: widget.child,
    );
  }
}
