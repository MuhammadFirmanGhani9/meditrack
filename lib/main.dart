import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'widget.dart';
import 'obat_saya.dart';
import 'jadwal.dart';
import 'laporan.dart';
import 'profil.dart';
import 'auth.dart';
import 'app_data.dart';

// =====================================================
// KONFIGURASI SUPABASE
// =====================================================
const String supabaseUrl = 'https://hmlnyjgydmrnrmpnuvju.supabase.co';
const String supabaseKey = 'sb_publishable_BAeBy36vyEcd98E0TaWYuQ_-lADnBma';

/// Titik masuk aplikasi.
///
/// Menginisialisasi binding Flutter dan koneksi Supabase sebelum
/// menjalankan [MediTrackApp].
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);

  runApp(const MediTrackApp());
}

// =====================================================
// DESIGN TOKEN
// =====================================================

/// Palet warna aplikasi.
///
/// Warna dasar (primary, background, surface) dipertahankan dari versi
/// sebelumnya. Warna lain diturunkan dari primary agar serasi.
class AppColors {
  AppColors._();

  // --- Warna dasar (dipertahankan) ---
  static const Color primary = Color(0xFF1E9E8E);
  static const Color background = Color(0xFFF7F9FA);
  static const Color surface = Colors.white;

  // --- Turunan primary ---
  static const Color primaryDark = Color(0xFF147A6E); // kontras teks putih
  static const Color primarySoft = Color(0xFFE5F5F1); // latar ikon/tile aktif

  // --- Netral ---
  static const Color border = Color(0xFFE4EAEA);
  static const Color textPrimary = Color(0xFF202B2A);
  static const Color textSecondary = Color(0xFF5B6867);
  static const Color textMuted = Color(0xFF8A9695);

  // --- Status ---
  static const Color warning = Color(0xFFC2410C);
  static const Color warningSoft = Color(0xFFFFF3E7);
  static const Color info = Color(0xFF2563EB);
  static const Color infoSoft = Color(0xFFEAF2FE);
  static const Color amber = Color(0xFFB45309);
  static const Color amberSoft = Color(0xFFFFF4E3);
  static const Color danger = Color(0xFFDC2626);
}

/// Skala ukuran yang dipakai konsisten di seluruh halaman Beranda.
class AppRadius {
  AppRadius._();

  static const double card = 16;
  static const double control = 12;
}

// =====================================================
// APLIKASI UTAMA
// =====================================================

/// Root aplikasi: mengatur tema Material 3 dan halaman awal ([AuthPage]).
class MediTrackApp extends StatelessWidget {
  const MediTrackApp({super.key});

  /// Dipertahankan agar referensi dari file lain tetap berfungsi.
  static const Color primaryColor = AppColors.primary;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediTrack',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        primaryColor: primaryColor,
        fontFamily: 'Poppins',
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          primary: primaryColor,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: const AuthPage(),
    );
  }
}

// =====================================================
// NAVIGASI UTAMA
// =====================================================

/// Kerangka navigasi bawah yang menampung lima halaman utama.
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  /// Berpindah tab. Indeks di luar 0..4 diabaikan.
  void _navigateTo(int index) {
    if (index < 0 || index > 4) return;

    setState(() {
      _currentIndex = index;
    });
  }

  late final List<Widget> _pages = [
    BerandaPage(onNavigate: _navigateTo),
    const ObatSayaPage(),
    const JadwalPage(),
    const LaporanPage(),
    const ProfilPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: CustomBottomNavBar(
        currentIndex: _currentIndex,
        onTap: _navigateTo,
      ),
    );
  }
}

// =====================================================
// HALAMAN BERANDA
// =====================================================

/// Halaman Beranda: ringkasan kepatuhan, jadwal obat hari ini, dan peringatan.
///
/// [onNavigate] dipanggil dengan indeks tab tujuan.
class BerandaPage extends StatefulWidget {
  final Function(int) onNavigate;

  const BerandaPage({super.key, required this.onNavigate});

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  static const double _maxContentWidth = 640;

  final AppData appData = AppData.instance;
  String _userName = 'Memuat...';

  @override
  void initState() {
    super.initState();
    _fetchUserProfile();
  }

  /// Mengambil nama pengguna dari tabel `profiles` sesuai akun yang login.
  Future<void> _fetchUserProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      final data = await Supabase.instance.client
          .from('profiles')
          .select('name')
          .eq('id', user.id)
          .single();

      if (mounted) {
        setState(() {
          _userName = data['name'] ?? 'Pengguna';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _userName = 'Pengguna';
        });
      }
    }
  }

  // ---------------------------------------------------
  // FUNGSI TANGGAL DAN WAKTU
  // ---------------------------------------------------

  /// Menggabungkan tanggal dan jam (format "HH:mm") sebuah jadwal obat.
  DateTime _getScheduleDateTime(MedicineSchedule schedule) {
    final parts = schedule.time.split(':');

    return DateTime(
      schedule.date.year,
      schedule.date.month,
      schedule.date.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }

  /// Format tanggal pendek, contoh: `18 Des 2026`.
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

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// Nama hari singkat, contoh: `Jum`.
  String _formatDay(DateTime date) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    return days[date.weekday - 1];
  }

  // ---------------------------------------------------
  // DATA BERANDA
  // ---------------------------------------------------

  List<MedicineSchedule> get _todaySchedules {
    final today = DateUtils.dateOnly(DateTime.now());

    final schedules = appData.medicineSchedules.where((item) {
      return DateUtils.isSameDay(item.date, today);
    }).toList();

    schedules.sort((a, b) {
      return _getScheduleDateTime(a).compareTo(_getScheduleDateTime(b));
    });

    return schedules;
  }

  List<Appointment> get _upcomingAppointments {
    final now = DateTime.now();

    final appointments = appData.appointments.where((item) {
      final dateTime = DateTime(
        item.date.year,
        item.date.month,
        item.date.day,
        int.parse(item.time.split(':')[0]),
        int.parse(item.time.split(':')[1]),
      );

      return dateTime.isAfter(now);
    }).toList();

    appointments.sort((a, b) {
      return a.date.compareTo(b.date);
    });

    return appointments;
  }

  int get _activeMedicineCount {
    return appData.medicines.where((item) => item.isActive).length;
  }

  int get _lowStockCount {
    return appData.medicines.where((item) {
      return item.isActive && item.stock <= item.minimumStock;
    }).length;
  }

  int get _weeklyTaken {
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final startOfWeek = today.subtract(Duration(days: today.weekday - 1));

    return appData.medicineSchedules.where((item) {
      final dateTime = _getScheduleDateTime(item);

      return !item.date.isBefore(startOfWeek) &&
          !item.date.isAfter(today) &&
          !dateTime.isAfter(now) &&
          item.isTaken;
    }).length;
  }

  int get _weeklyDue {
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final startOfWeek = today.subtract(Duration(days: today.weekday - 1));

    return appData.medicineSchedules.where((item) {
      final dateTime = _getScheduleDateTime(item);

      return !item.date.isBefore(startOfWeek) &&
          !item.date.isAfter(today) &&
          !dateTime.isAfter(now);
    }).length;
  }

  double get _weeklyAdherence {
    if (_weeklyDue == 0) return 0;
    return _weeklyTaken / _weeklyDue;
  }

  // ---------------------------------------------------
  // BUILD BERANDA
  // ---------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appData,
      builder: (context, child) {
        return SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(context),
                    const SizedBox(height: 24),
                    _buildAdherenceCard(),
                    const SizedBox(height: 16),
                    _buildStatsRow(),
                    const SizedBox(height: 28),
                    _buildScheduleHeader(),
                    const SizedBox(height: 12),
                    _buildTodaySchedules(),
                    const SizedBox(height: 20),
                    _buildWarningCards(),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ===================================================
  // HEADER
  // ===================================================

  /// Header berisi avatar, sapaan nama, tombol notifikasi, dan tombol keluar.
  Widget _buildHeader(BuildContext context) {
    final hasPending = _todaySchedules.any((item) => !item.isTaken);

    return Row(
      children: [
        const _IconBadge(
          icon: Icons.person_rounded,
          color: AppColors.primary,
          background: AppColors.primarySoft,
          size: 48,
          iconSize: 28,
          radius: 16,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Halo,',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 2),
              Text(
                _userName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        _SquareIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notifikasi',
          showBadge: hasPending,
          onTap: () => _showNotifications(context),
        ),
        const SizedBox(width: 8),
        _SquareIconButton(
          icon: Icons.logout_rounded,
          tooltip: 'Keluar',
          iconColor: AppColors.danger,
          onTap: () => _signOut(context),
        ),
      ],
    );
  }

  /// Keluar dari akun Supabase lalu kembali ke [AuthPage].
  Future<void> _signOut(BuildContext context) async {
    await Supabase.instance.client.auth.signOut();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const AuthPage()),
        (route) => false,
      );
    }
  }

  // ===================================================
  // KARTU KEPATUHAN
  // ===================================================

  /// Kartu ringkasan kepatuhan minggu ini (persentase, progres, mini chart).
  Widget _buildAdherenceCard() {
    final percentage = _weeklyAdherence;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(AppRadius.card + 4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kepatuhan minggu ini',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${(percentage * 100).round()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 40,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              _buildMiniChart(),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: percentage,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$_weeklyTaken dari $_weeklyDue jadwal yang sudah jatuh tempo dikonfirmasi',
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }

  /// Diagram batang 7 hari terakhir; tinggi batang = rasio obat diminum.
  Widget _buildMiniChart() {
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);

    final values = List.generate(7, (index) {
      final date = today.subtract(Duration(days: 6 - index));

      final schedules = appData.medicineSchedules.where((item) {
        return DateUtils.isSameDay(item.date, date);
      }).toList();

      final due = schedules.where((item) {
        return !_getScheduleDateTime(item).isAfter(now);
      }).toList();

      if (due.isEmpty) return 0.0;

      final taken = due.where((item) => item.isTaken).length;

      return taken / due.length;
    });

    return SizedBox(
      width: 94,
      height: 40,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: values.map((value) {
          final height = 8 + (value * 28);

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: value > 0 ? 0.95 : 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ===================================================
  // KARTU STATISTIK
  // ===================================================

  /// Dua kartu statistik: jumlah obat aktif dan jadwal kontrol.
  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: _StatTile(
            icon: Icons.medication_rounded,
            count: '$_activeMedicineCount',
            label: 'Obat aktif',
            color: AppColors.primary,
            background: AppColors.primarySoft,
            onTap: () => widget.onNavigate(1),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatTile(
            icon: Icons.calendar_month_rounded,
            count: '${_upcomingAppointments.length}',
            label: 'Jadwal kontrol',
            color: AppColors.amber,
            background: AppColors.amberSoft,
            onTap: () => widget.onNavigate(2),
          ),
        ),
      ],
    );
  }

  // ===================================================
  // JUDUL JADWAL
  // ===================================================

  /// Judul seksi jadwal hari ini beserta tautan "Lihat semua".
  Widget _buildScheduleHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jadwal obat hari ini',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Jangan lupa konsumsi obat Anda',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => widget.onNavigate(2),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            minimumSize: const Size(48, 40),
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: const Text(
            'Lihat semua',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  // ===================================================
  // DAFTAR JADWAL HARI INI
  // ===================================================

  /// Daftar jadwal obat hari ini, atau keadaan kosong bila tidak ada.
  Widget _buildTodaySchedules() {
    final schedules = _todaySchedules;

    if (schedules.isEmpty) {
      return _SurfaceCard(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              const Icon(
                Icons.event_available_rounded,
                size: 32,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 10),
              const Text(
                'Belum ada jadwal obat hari ini',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Jadwal konsumsi obat Anda akan muncul di sini.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: schedules.map((schedule) {
        final medicine = appData.getMedicineById(schedule.medicineId);

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _ScheduleTile(
            time: schedule.time,
            medicine: medicine?.name ?? 'Obat tidak ditemukan',
            dosage: schedule.dosage,
            isTaken: schedule.isTaken,
            onToggle: () => appData.toggleMedicineTaken(schedule.id),
          ),
        );
      }).toList(),
    );
  }

  // ===================================================
  // KARTU PERINGATAN
  // ===================================================

  /// Dua kartu info: status stok obat dan jadwal kontrol terdekat.
  Widget _buildWarningCards() {
    final lowStock = _lowStockCount;
    final nearest = _upcomingAppointments.isNotEmpty
        ? _upcomingAppointments.first
        : null;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _InfoTile(
              icon: Icons.warning_amber_rounded,
              title: lowStock > 0 ? 'Stok menipis' : 'Stok obat',
              subtitle: lowStock > 0
                  ? '$lowStock obat perlu diperiksa'
                  : 'Stok obat mencukupi',
              color: lowStock > 0 ? AppColors.warning : AppColors.primaryDark,
              background: lowStock > 0
                  ? AppColors.warningSoft
                  : AppColors.primarySoft,
              onTap: () => widget.onNavigate(1),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _InfoTile(
              icon: Icons.calendar_month_rounded,
              title: 'Kontrol terdekat',
              subtitle: nearest == null
                  ? 'Belum ada jadwal kontrol'
                  : '${_formatDay(nearest.date)}, ${_formatDate(nearest.date)}\n${nearest.hospital}',
              color: AppColors.info,
              background: AppColors.infoSoft,
              onTap: () => widget.onNavigate(2),
            ),
          ),
        ],
      ),
    );
  }

  // ===================================================
  // NOTIFIKASI
  // ===================================================

  /// Menampilkan bottom sheet notifikasi (pengingat obat, stok, kontrol).
  void _showNotifications(BuildContext context) {
    final pending = _todaySchedules.where((item) => !item.isTaken).length;
    final nextAppointment = _upcomingAppointments.isNotEmpty
        ? _upcomingAppointments.first
        : null;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Notifikasi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                if (pending > 0)
                  _NotificationRow(
                    icon: Icons.medication_outlined,
                    title: 'Pengingat konsumsi obat',
                    description:
                        'Ada $pending jadwal obat hari ini yang belum dikonfirmasi.',
                    color: AppColors.primaryDark,
                  )
                else
                  const _NotificationRow(
                    icon: Icons.check_circle_outline,
                    title: 'Jadwal obat hari ini',
                    description:
                        'Semua jadwal obat hari ini sudah dikonfirmasi.',
                    color: AppColors.primaryDark,
                  ),
                if (_lowStockCount > 0)
                  _NotificationRow(
                    icon: Icons.warning_amber_rounded,
                    title: 'Peringatan stok obat',
                    description:
                        'Ada $_lowStockCount obat yang stoknya mencapai batas minimum.',
                    color: AppColors.warning,
                  ),
                if (nextAppointment != null)
                  _NotificationRow(
                    icon: Icons.calendar_month_outlined,
                    title: 'Jadwal kontrol berikutnya',
                    description:
                        '${nextAppointment.doctor} • ${_formatDate(nextAppointment.date)}',
                    color: AppColors.info,
                  ),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
                    ),
                    child: const Text('Tutup'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// =====================================================
// KOMPONEN REUSABLE
// =====================================================

/// Kontainer putih dengan border tipis dan sudut membulat.
///
/// Dipakai semua kartu di Beranda agar tampilan permukaan seragam.
/// Tanpa shadow: pemisahan visual cukup dari border.
class _SurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color? borderColor;

  const _SurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = AppColors.surface,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: borderColor ?? AppColors.border),
      ),
      child: child,
    );
  }
}

/// Kotak ikon berwarna lembut (latar [background], ikon [color]).
class _IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;
  final double size;
  final double iconSize;
  final double radius;

  const _IconBadge({
    required this.icon,
    required this.color,
    required this.background,
    this.size = 40,
    this.iconSize = 22,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, color: color, size: iconSize),
    );
  }
}

/// Tombol ikon persegi (header). Area sentuh 46x46 dengan tooltip.
///
/// [showBadge] menampilkan titik merah penanda ada hal yang belum selesai.
class _SquareIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color iconColor;
  final bool showBadge;

  const _SquareIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor = AppColors.textPrimary,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.control),
          onTap: onTap,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(color: AppColors.border),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, color: iconColor, size: 24),
                if (showBadge)
                  Positioned(
                    right: 11,
                    top: 10,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.surface,
                          width: 1.5,
                        ),
                      ),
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

/// Kartu statistik kecil: ikon, angka, dan label; dapat diketuk ([onTap]).
class _StatTile extends StatelessWidget {
  final IconData icon;
  final String count;
  final String label;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  const _StatTile({
    required this.icon,
    required this.count,
    required this.label,
    required this.color,
    required this.background,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: _SurfaceCard(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          child: Row(
            children: [
              _IconBadge(icon: icon, color: color, background: background),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      count,
                      style: const TextStyle(
                        fontSize: 20,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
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

/// Satu baris jadwal obat: jam, nama obat, dosis, dan tombol konfirmasi.
///
/// Saat [isTaken] true, kartu diberi tint primary lembut dan tombol terisi.
class _ScheduleTile extends StatelessWidget {
  final String time;
  final String medicine;
  final String dosage;
  final bool isTaken;
  final VoidCallback onToggle;

  const _ScheduleTile({
    required this.time,
    required this.medicine,
    required this.dosage,
    required this.isTaken,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      color: isTaken ? AppColors.primarySoft : AppColors.surface,
      borderColor: isTaken ? AppColors.primarySoft : AppColors.border,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 50,
            child: Text(
              time,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Container(width: 1, height: 32, color: AppColors.border),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  medicine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dosage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: isTaken ? 'Batalkan konfirmasi' : 'Konfirmasi konsumsi',
            onPressed: onToggle,
            style: IconButton.styleFrom(
              backgroundColor: isTaken
                  ? AppColors.primaryDark
                  : AppColors.surface,
              foregroundColor: isTaken ? Colors.white : AppColors.textMuted,
              side: isTaken
                  ? BorderSide.none
                  : const BorderSide(color: AppColors.border),
              fixedSize: const Size(40, 40),
              padding: EdgeInsets.zero,
            ),
            icon: Icon(
              isTaken ? Icons.check_rounded : Icons.circle_outlined,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu info berwarna (stok, kontrol terdekat) dengan judul dan isi singkat.
class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  const _InfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.background,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: _SurfaceCard(
          color: background,
          borderColor: color.withValues(alpha: 0.12),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: color, size: 20),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textPrimary,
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

/// Satu baris item pada bottom sheet notifikasi: ikon, judul, deskripsi.
class _NotificationRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color color;

  const _NotificationRow({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconBadge(
            icon: icon,
            color: color,
            background: color.withValues(alpha: 0.10),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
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
        ],
      ),
    );
  }
}
