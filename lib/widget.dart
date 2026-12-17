import 'package:flutter/material.dart';

import 'main.dart' show AppColors;

/// Judul halaman (AppBar) dengan garis bawah tipis.
class CustomPageTitle extends StatelessWidget implements PreferredSizeWidget {
  /// Teks judul.
  final String title;

  /// Menampilkan tombol kembali kustom bila true.
  final bool showBackButton;

  const CustomPageTitle({
    super.key,
    required this.title,
    this.showBackButton = false,
  });

  /// Mengembalikan [AppBar] berisi judul dan tombol kembali opsional.
  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: showBackButton ? 4 : 20,
      shape: const Border(bottom: BorderSide(color: AppColors.border)),
      leading: showBackButton
          ? IconButton(
              tooltip: 'Kembali',
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: AppColors.textPrimary,
              ),
              onPressed: () => Navigator.pop(context),
            )
          : null,
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// Tinggi AppBar standar.
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

/// Latar isi halaman yang memenuhi ruang tersedia.
class PageBody extends StatelessWidget {
  /// Isi halaman.
  final Widget child;

  /// Jarak isi dari tepi.
  final EdgeInsetsGeometry padding;

  const PageBody({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  /// Mengembalikan kontainer berwarna latar aplikasi berisi [child].
  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      width: double.infinity,
      height: double.infinity,
      padding: padding,
      child: child,
    );
  }
}

/// Navbar bawah dengan lima tab utama.
class CustomBottomNavBar extends StatelessWidget {
  /// Indeks tab aktif.
  final int currentIndex;

  /// Dipanggil dengan indeks tab yang diketuk.
  final Function(int) onTap;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  /// Mengembalikan navbar dengan garis atas tipis sebagai pemisah.
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.surface,
        elevation: 0,
        currentIndex: currentIndex,
        onTap: onTap,
        selectedItemColor: AppColors.primaryDark,
        unselectedItemColor: AppColors.textSecondary,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.medication_outlined),
            activeIcon: Icon(Icons.medication_rounded),
            label: 'Obat Saya',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today_outlined),
            activeIcon: Icon(Icons.calendar_today_rounded),
            label: 'Jadwal',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            activeIcon: Icon(Icons.bar_chart_rounded),
            label: 'Laporan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
