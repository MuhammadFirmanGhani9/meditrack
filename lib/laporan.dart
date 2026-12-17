import 'package:flutter/material.dart';

import 'widget.dart';
import 'app_data.dart';
import 'main.dart' show AppColors, AppRadius;

// =====================================================
// HALAMAN LAPORAN
// =====================================================

/// Halaman Laporan: tingkat kepatuhan, statistik, grafik per periode,
/// ringkasan per obat, dan riwayat konsumsi.
class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  static const double _maxContentWidth = 640;

  final AppData appData = AppData.instance;

  String _selectedPeriod = '7 Hari';

  // ---------------------------------------------------
  // PERHITUNGAN DATA (logika tidak diubah)
  // ---------------------------------------------------

  /// Menggabungkan tanggal dan waktu ("HH:mm") sebuah jadwal.
  DateTime _scheduleDateTime(MedicineSchedule schedule) {
    final parts = schedule.time.split(':');

    return DateTime(
      schedule.date.year,
      schedule.date.month,
      schedule.date.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }

  /// Jadwal yang masuk periode laporan terpilih.
  List<MedicineSchedule> get _filteredSchedules {
    final now = DateTime.now();
    DateTime startDate;

    switch (_selectedPeriod) {
      case '30 Hari':
        startDate = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(const Duration(days: 29));
        break;
      case '3 Bulan':
        startDate = DateTime(now.year, now.month - 2, 1);
        break;
      default:
        startDate = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(const Duration(days: 6));
    }

    final endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);

    return appData.medicineSchedules.where((schedule) {
      final dateTime = _scheduleDateTime(schedule);

      return !dateTime.isBefore(startDate) && !dateTime.isAfter(endDate);
    }).toList();
  }

  /// Jadwal yang sudah dikonfirmasi.
  int get totalDikonsumsi {
    return _filteredSchedules.where((item) => item.isTaken).length;
  }

  /// Jadwal yang waktunya sudah lewat tetapi belum dikonfirmasi.
  int get totalTerlewat {
    final now = DateTime.now();

    return _filteredSchedules.where((item) {
      return !item.isTaken && !_scheduleDateTime(item).isAfter(now);
    }).length;
  }

  /// Jadwal yang waktunya belum tiba.
  int get totalMenunggu {
    final now = DateTime.now();

    return _filteredSchedules.where((item) {
      return !item.isTaken && _scheduleDateTime(item).isAfter(now);
    }).length;
  }

  /// Total jadwal yang sudah jatuh tempo.
  int get totalJadwalJatuhTempo {
    return totalDikonsumsi + totalTerlewat;
  }

  /// Persentase kepatuhan (0-100) dari jadwal yang sudah jatuh tempo.
  double get adherencePercentage {
    if (totalJadwalJatuhTempo == 0) return 0;

    return totalDikonsumsi / totalJadwalJatuhTempo * 100;
  }

  /// Format tanggal panjang, contoh: `18 Desember 2026`.
  String _formatDate(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// Status jadwal: `Dikonfirmasi`, `Terlewat`, atau `Menunggu`.
  String _getStatus(MedicineSchedule schedule) {
    if (schedule.isTaken) return 'Dikonfirmasi';

    if (!_scheduleDateTime(schedule).isAfter(DateTime.now())) {
      return 'Terlewat';
    }

    return 'Menunggu';
  }

  /// Ringkasan per obat: nama, jumlah dikonfirmasi, dan jumlah jatuh tempo.
  List<Map<String, dynamic>> get _medicineReports {
    final reports = <Map<String, dynamic>>[];

    for (final medicine in appData.medicines) {
      final schedules = _filteredSchedules
          .where((item) => item.medicineId == medicine.id)
          .toList();

      if (schedules.isEmpty) continue;

      final consumed = schedules.where((item) => item.isTaken).length;

      final due = schedules.where((item) {
        return !_scheduleDateTime(item).isAfter(DateTime.now());
      }).length;

      reports.add({'name': medicine.name, 'consumed': consumed, 'total': due});
    }

    return reports;
  }

  /// Data batang grafik sesuai periode terpilih (label dan persentase).
  List<Map<String, dynamic>> get _chartData {
    final now = DateTime.now();
    final result = <Map<String, dynamic>>[];

    if (_selectedPeriod == '7 Hari') {
      for (int i = 6; i >= 0; i--) {
        final date = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(Duration(days: i));

        result.add(
          _createChartItem(
            label: _dayName(date.weekday),
            date: date,
            nextDate: date.add(const Duration(days: 1)),
          ),
        );
      }
    } else if (_selectedPeriod == '30 Hari') {
      final start = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(const Duration(days: 29));

      for (int i = 0; i < 5; i++) {
        final date = start.add(Duration(days: i * 7));
        final nextDate = date.add(const Duration(days: 7));

        result.add(
          _createChartItem(label: 'M${i + 1}', date: date, nextDate: nextDate),
        );
      }
    } else {
      for (int i = 2; i >= 0; i--) {
        final date = DateTime(now.year, now.month - i, 1);
        final nextDate = DateTime(date.year, date.month + 1, 1);

        result.add(
          _createChartItem(
            label: _monthName(date.month),
            date: date,
            nextDate: nextDate,
          ),
        );
      }
    }

    return result;
  }

  /// Membuat satu batang grafik: persentase konsumsi pada rentang
  /// [date] sampai sebelum [nextDate], dengan label [label].
  Map<String, dynamic> _createChartItem({
    required String label,
    required DateTime date,
    required DateTime nextDate,
  }) {
    final schedules = appData.medicineSchedules.where((item) {
      final scheduleDate = _scheduleDateTime(item);

      return !scheduleDate.isBefore(date) &&
          scheduleDate.isBefore(nextDate) &&
          !scheduleDate.isAfter(DateTime.now());
    }).toList();

    final consumed = schedules.where((item) => item.isTaken).length;

    final percentage = schedules.isEmpty
        ? 0.0
        : consumed / schedules.length * 100;

    return {'day': label, 'value': percentage};
  }

  /// Nama hari singkat dari [weekday] (1 = Senin).
  String _dayName(int weekday) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    return days[weekday - 1];
  }

  /// Nama bulan singkat dari [month] (1 = Januari).
  String _monthName(int month) {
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

    return months[month - 1];
  }

  // ---------------------------------------------------
  // BUILD
  // ---------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appData,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: const CustomPageTitle(
            title: 'Laporan',
            showBackButton: false,
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionTitle(
                        title: 'Ringkasan aktivitas',
                        subtitle:
                            'Pantau kepatuhan dan riwayat konsumsi obat Anda.',
                        large: true,
                      ),

                      const SizedBox(height: 20),

                      _buildAdherenceCard(),

                      const SizedBox(height: 16),

                      _buildStatistics(),

                      const SizedBox(height: 28),

                      const _SectionTitle(
                        title: 'Grafik konsumsi obat',
                        subtitle: 'Pantau perkembangan konsumsi obat Anda',
                      ),

                      const SizedBox(height: 12),

                      _buildChartCard(),

                      const SizedBox(height: 28),

                      const _SectionTitle(
                        title: 'Ringkasan per obat',
                        subtitle: 'Persentase konsumsi setiap obat',
                      ),

                      const SizedBox(height: 12),

                      _buildMedicineReports(),

                      const SizedBox(height: 28),

                      const _SectionTitle(
                        title: 'Riwayat konsumsi',
                        subtitle: 'Aktivitas konsumsi obat terbaru',
                      ),

                      const SizedBox(height: 12),

                      _buildHistory(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------
  // KARTU KEPATUHAN
  // ---------------------------------------------------

  /// Kartu utama tingkat kepatuhan: persentase, progres, dan keterangan.
  Widget _buildAdherenceCard() {
    final percentage = adherencePercentage;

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
            'Tingkat kepatuhan konsumsi',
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
                '${percentage.toStringAsFixed(0)}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 40,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text(
                  'kepatuhan',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: percentage / 100,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$totalDikonsumsi dari $totalJadwalJatuhTempo jadwal yang jatuh tempo telah dikonfirmasi.',
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------
  // STATISTIK
  // ---------------------------------------------------

  /// Dua kartu angka: jumlah dikonsumsi dan jumlah terlewat.
  Widget _buildStatistics() {
    return Row(
      children: [
        Expanded(
          child: _StatTile(
            title: 'Dikonsumsi',
            value: '$totalDikonsumsi',
            icon: Icons.check_circle_outline_rounded,
            color: AppColors.primaryDark,
            background: AppColors.primarySoft,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatTile(
            title: 'Terlewat',
            value: '$totalTerlewat',
            icon: Icons.cancel_outlined,
            color: AppColors.danger,
            background: AppColors.danger.withValues(alpha: 0.10),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------
  // GRAFIK
  // ---------------------------------------------------

  /// Kartu grafik batang: pemilih periode, batang persentase per label, dan
  /// catatan perhitungan.
  Widget _buildChartCard() {
    final chartItems = _chartData;

    return _SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['7 Hari', '30 Hari', '3 Bulan'].map((period) {
              final selected = _selectedPeriod == period;

              return ChoiceChip(
                label: Text(
                  period,
                  style: TextStyle(
                    fontSize: 12,
                    color: selected ? Colors.white : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                selected: selected,
                selectedColor: AppColors.primaryDark,
                backgroundColor: AppColors.surface,
                showCheckmark: false,
                side: BorderSide(
                  color: selected ? AppColors.primaryDark : AppColors.border,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                onSelected: (_) {
                  setState(() {
                    _selectedPeriod = period;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 160,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: chartItems.map((item) {
                final double value = item['value'];

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '${value.toStringAsFixed(0)}%',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: value / 100,
                              widthFactor: 0.7,
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const Divider(
                          color: AppColors.border,
                          height: 9,
                          thickness: 1,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item['day'],
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Grafik dihitung berdasarkan jadwal yang sudah jatuh tempo.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------
  // RINGKASAN PER OBAT
  // ---------------------------------------------------

  /// Daftar progres konsumsi per obat, atau keadaan kosong bila tidak ada.
  Widget _buildMedicineReports() {
    final reports = _medicineReports;

    if (reports.isEmpty) {
      return const _EmptyCard(message: 'Belum ada data konsumsi obat.');
    }

    return _SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          for (int i = 0; i < reports.length; i++) ...[
            if (i > 0) const SizedBox(height: 18),
            _buildMedicineReportItem(reports[i]),
          ],
        ],
      ),
    );
  }

  /// Satu baris ringkasan obat: nama, persentase, bar progres, dan keterangan.
  /// [medicine] berisi kunci `name`, `consumed`, dan `total`.
  Widget _buildMedicineReportItem(Map<String, dynamic> medicine) {
    final int consumed = medicine['consumed'];
    final int total = medicine['total'];
    final double percentage = total == 0 ? 0 : consumed / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                medicine['name'],
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Text(
              '${(percentage * 100).toStringAsFixed(0)}%',
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: percentage,
            minHeight: 8,
            backgroundColor: AppColors.border,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$consumed dari $total jadwal dikonfirmasi',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  // ---------------------------------------------------
  // RIWAYAT
  // ---------------------------------------------------

  /// Riwayat konsumsi terurut dari terbaru, dipisah garis tipis antar baris.
  Widget _buildHistory() {
    final history = List<MedicineSchedule>.from(_filteredSchedules);

    history.sort((a, b) {
      return _scheduleDateTime(b).compareTo(_scheduleDateTime(a));
    });

    if (history.isEmpty) {
      return const _EmptyCard(message: 'Belum ada riwayat konsumsi obat.');
    }

    return _SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          for (int i = 0; i < history.length; i++) ...[
            if (i > 0) const Divider(color: AppColors.border, height: 1),
            _buildHistoryItem(history[i]),
          ],
        ],
      ),
    );
  }

  /// Satu baris riwayat: nama obat, tanggal-jam, dan lencana status.
  Widget _buildHistoryItem(MedicineSchedule schedule) {
    final medicine = appData.getMedicineById(schedule.medicineId);
    final status = _getStatus(schedule);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  medicine?.name ?? 'Obat tidak ditemukan',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${schedule.time} • ${_formatDate(schedule.date)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _StatusChip(status: status),
        ],
      ),
    );
  }
}

// =====================================================
// KOMPONEN REUSABLE
// =====================================================

/// Kontainer putih dengan border tipis dan sudut membulat (tanpa shadow).
class _SurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _SurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

/// Judul seksi dengan subjudul. [large] untuk judul halaman paling atas.
class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool large;

  const _SectionTitle({
    required this.title,
    required this.subtitle,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: large ? 18 : 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: large ? 13 : 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// Kartu statistik: ikon, angka besar, dan judul.
///
/// [title] label, [value] angka, [icon] ikon, [color] warna ikon, dan
/// [background] latar ikon.
class _StatTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Color background;

  const _StatTile({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Lencana status riwayat. [status] bernilai `Dikonfirmasi`, `Terlewat`,
/// atau `Menunggu`; warna mengikuti status.
class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final isConfirmed = status == 'Dikonfirmasi';
    final isMissed = status == 'Terlewat';

    final color = isConfirmed
        ? AppColors.primaryDark
        : isMissed
        ? AppColors.danger
        : AppColors.amber;

    final background = isConfirmed
        ? AppColors.primarySoft
        : isMissed
        ? AppColors.danger.withValues(alpha: 0.10)
        : AppColors.amberSoft;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

/// Kartu keadaan kosong dengan ikon dan pesan singkat [message].
class _EmptyCard extends StatelessWidget {
  final String message;

  const _EmptyCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      child: Column(
        children: [
          const Icon(
            Icons.insert_chart_outlined_rounded,
            color: AppColors.textMuted,
            size: 32,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
