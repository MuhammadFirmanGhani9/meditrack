import 'package:flutter/material.dart';

import 'main.dart' show AppColors, AppRadius;
import 'signin.dart';
import 'signup.dart';
import 'user_role.dart';

/// Halaman awal aplikasi: identitas MediTrack serta aksi Masuk dan Daftar.
class AuthPage extends StatelessWidget {
  const AuthPage({super.key});

  static const double _maxContentWidth = 440;

  /// Menampilkan bottom sheet pilihan peran.
  ///
  /// [context] adalah context halaman, dipakai untuk navigasi setelah sheet
  /// ditutup. [isSignIn] true membuka [SignInPage], false membuka
  /// [SignUpPage].
  void _showRoleSelectionModal(BuildContext context, bool isSignIn) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    isSignIn ? 'Masuk sebagai' : 'Daftar sebagai',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pilih peran Anda untuk melanjutkan.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                _RoleOption(
                  icon: Icons.personal_injury_outlined,
                  title: UserRole.careRecipient.displayName,
                  description: UserRole.careRecipient.description,
                  onTap: () => _openRolePage(
                    context,
                    modalContext,
                    isSignIn
                        ? const SignInPage(userRole: UserRole.careRecipient)
                        : const SignUpPage(userRole: UserRole.careRecipient),
                  ),
                ),
                const SizedBox(height: 12),
                _RoleOption(
                  icon: Icons.health_and_safety_outlined,
                  title: UserRole.caregiver.displayName,
                  description: UserRole.caregiver.description,
                  onTap: () => _openRolePage(
                    context,
                    modalContext,
                    isSignIn
                        ? const SignInPage(userRole: UserRole.caregiver)
                        : const SignUpPage(userRole: UserRole.caregiver),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Menutup bottom sheet lalu membuka [page].
  ///
  /// [context] milik halaman, [modalContext] milik bottom sheet.
  void _openRolePage(
    BuildContext context,
    BuildContext modalContext,
    Widget page,
  ) {
    Navigator.pop(modalContext);
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  /// Membangun tata letak responsif: identitas di tengah, aksi di bawah.
  ///
  /// Halaman dapat digulir bila layar terlalu pendek. Mengembalikan
  /// [Scaffold] halaman autentikasi.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: _maxContentWidth,
                    minHeight: constraints.maxHeight,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Penyeimbang agar identitas berada di tengah.
                        const SizedBox.shrink(),
                        const _BrandHeader(),
                        _buildActions(context),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Membangun tombol utama "Masuk" dan tombol sekunder "Daftar Akun Baru".
  ///
  /// [context] diteruskan ke bottom sheet. Mengembalikan kolom kedua tombol.
  Widget _buildActions(BuildContext context) {
    const buttonSize = Size.fromHeight(52);
    const labelStyle = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
    );

    return Column(
      children: [
        FilledButton(
          onPressed: () => _showRoleSelectionModal(context, true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryDark,
            foregroundColor: Colors.white,
            minimumSize: buttonSize,
            shape: shape,
          ),
          child: const Text('Masuk', style: labelStyle),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => _showRoleSelectionModal(context, false),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            side: const BorderSide(color: AppColors.primary),
            minimumSize: buttonSize,
            shape: shape,
          ),
          child: const Text('Daftar Akun Baru', style: labelStyle),
        ),
      ],
    );
  }
}

/// Logo, nama, dan keterangan singkat aplikasi.
class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  /// Mengembalikan kolom identitas yang rata tengah.
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              Icons.medication_liquid,
              color: Colors.white,
              size: 48,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'MediTrack',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Medication Reminder &\nMonitoring System',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu pilihan peran yang dapat diketuk, difokuskan, dan di-hover.
class _RoleOption extends StatelessWidget {
  /// Ikon peran.
  final IconData icon;

  /// Nama peran.
  final String title;

  /// Penjelasan singkat peran.
  final String description;

  /// Aksi saat kartu dipilih.
  final VoidCallback onTap;

  const _RoleOption({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  /// Mengembalikan kartu berisi ikon, teks, dan penanda panah.
  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        hoverColor: AppColors.primarySoft.withValues(alpha: 0.5),
        focusColor: AppColors.primarySoft,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                child: Icon(icon, color: AppColors.primaryDark, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
