import 'package:flutter/material.dart';

import 'widget.dart';
import 'app_data.dart';
import 'main.dart' show AppColors, AppRadius;

/// Warna utama aplikasi. Dipertahankan agar referensi dari file lain tetap
/// berfungsi; nilainya mengikuti [AppColors.primary].
const Color primaryColor = AppColors.primary;

// =====================================================
// HALAMAN JADWAL
// =====================================================

/// Halaman Jadwal dengan dua tab: Jadwal Obat (kalender mingguan) dan
/// Jadwal Kontrol (daftar pemeriksaan kesehatan).
class JadwalPage extends StatefulWidget {
  const JadwalPage({super.key});

  @override
  State<JadwalPage> createState() => _JadwalPageState();
}

class _JadwalPageState extends State<JadwalPage> {
  static const double _maxContentWidth = 640;

  // 0 = Jadwal Obat, 1 = Jadwal Kontrol
  int _selectedTab = 0;

  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());

  final List<String> _dayNames = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  final List<String> _monthNames = [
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomPageTitle(title: 'Jadwal', showBackButton: false),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  const SizedBox(height: 12),

                  _buildTabToggle(),

                  const SizedBox(height: 16),

                  Expanded(
                    child: _selectedTab == 0
                        ? _buildMedicineSchedule()
                        : _buildAppointmentSchedule(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ===================================================
  // TAB JADWAL OBAT DAN KONTROL
  // ===================================================

  /// Segmented control dua tab: Jadwal Obat dan Jadwal Kontrol.
  Widget _buildTabToggle() {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.control + 4),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _buildTabItem('Jadwal Obat', 0),
          _buildTabItem('Jadwal Kontrol', 1),
        ],
      ),
    );
  }

  /// Satu segmen tab. [title] teks tab, [index] indeks tab yang dipilih saat
  /// diketuk.
  Widget _buildTabItem(String title, int index) {
    final isSelected = _selectedTab == index;

    return Expanded(
      child: Material(
        color: isSelected ? AppColors.primaryDark : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.control),
          onTap: () {
            setState(() {
              _selectedTab = index;
            });
          },
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ===================================================
  // JADWAL OBAT
  // ===================================================

  /// Isi tab Jadwal Obat: kalender mingguan, daftar jadwal tanggal terpilih,
  /// dan tombol tambah jadwal.
  Widget _buildMedicineSchedule() {
    return ListenableBuilder(
      listenable: AppData.instance,
      builder: (context, child) {
        final schedules =
            AppData.instance.medicineSchedules
                .where(
                  (schedule) =>
                      DateUtils.isSameDay(schedule.date, _selectedDate),
                )
                .toList()
              ..sort((a, b) => a.time.compareTo(b.time));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCalendar(),

            const SizedBox(height: 16),

            const Divider(color: AppColors.border, height: 1),

            const SizedBox(height: 16),

            const Text(
              'Jadwal Obat',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 2),

            Text(
              _formatSelectedDate(_selectedDate),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),

            const SizedBox(height: 12),

            Expanded(
              child: schedules.isEmpty
                  ? _buildEmptyState(
                      icon: Icons.medication_outlined,
                      message: 'Belum ada jadwal obat',
                      subtitle:
                          'Tambahkan jadwal konsumsi obat untuk tanggal ini.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 12),
                      itemCount: schedules.length,
                      itemBuilder: (context, index) {
                        final schedule = schedules[index];

                        final medicine = AppData.instance.getMedicineById(
                          schedule.medicineId,
                        );

                        if (medicine == null) {
                          return const SizedBox.shrink();
                        }

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _MedicineScheduleRow(
                            time: schedule.time,
                            name: medicine.name,
                            dosage: schedule.dosage,
                            isTaken: schedule.isTaken,
                            onTap: () => _openEditMedicineSchedule(schedule),
                            onToggle: () {
                              AppData.instance.toggleMedicineTaken(schedule.id);
                            },
                          ),
                        );
                      },
                    ),
            ),

            _buildPrimaryButton(
              icon: Icons.add_rounded,
              title: 'Tambah Jadwal',
              onPressed: _openAddMedicineSchedule,
            ),

            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  // ===================================================
  // KALENDER MINGGUAN
  // ===================================================

  /// Kalender satu minggu (Senin-Minggu) dengan navigasi minggu sebelumnya
  /// dan berikutnya. Mengetuk hari akan memilih tanggal tersebut.
  Widget _buildCalendar() {
    // Menentukan hari Senin pada minggu tanggal terpilih.
    final monday = _selectedDate.subtract(
      Duration(days: _selectedDate.weekday - 1),
    );

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: 'Minggu sebelumnya',
              onPressed: () {
                setState(() {
                  _selectedDate = _selectedDate.subtract(
                    const Duration(days: 7),
                  );
                });
              },
              icon: const Icon(Icons.chevron_left_rounded),
              color: AppColors.textPrimary,
            ),

            Text(
              '${_monthNames[_selectedDate.month - 1]} ${_selectedDate.year}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),

            IconButton(
              tooltip: 'Minggu berikutnya',
              onPressed: () {
                setState(() {
                  _selectedDate = _selectedDate.add(const Duration(days: 7));
                });
              },
              icon: const Icon(Icons.chevron_right_rounded),
              color: AppColors.textPrimary,
            ),
          ],
        ),

        const SizedBox(height: 8),

        Row(
          children: List.generate(7, (index) {
            final date = monday.add(Duration(days: index));

            final isSelected = DateUtils.isSameDay(date, _selectedDate);

            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _CalendarDay(
                  dayName: _dayNames[index],
                  dayNumber: date.day,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      _selectedDate = date;
                    });
                  },
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  /// Format tanggal panjang, contoh: `Jumat, 18 Des 2026`.
  String _formatSelectedDate(DateTime date) {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

    return '${days[date.weekday - 1]}, ${date.day} '
        '${_monthNames[date.month - 1]} ${date.year}';
  }

  /// Membuka form edit untuk [schedule]; memuat ulang tampilan bila disimpan.
  Future<void> _openEditMedicineSchedule(MedicineSchedule schedule) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => TambahJadwalObatPage(
          selectedDate: _selectedDate,
          schedule: schedule,
        ),
      ),
    );

    if (result == true && mounted) {
      setState(() {});
    }
  }

  // ===================================================
  // JADWAL KONTROL
  // ===================================================

  /// Isi tab Jadwal Kontrol: daftar pemeriksaan terurut tanggal dan tombol
  /// tambah jadwal kontrol.
  Widget _buildAppointmentSchedule() {
    return ListenableBuilder(
      listenable: AppData.instance,
      builder: (context, child) {
        final appointments = [...AppData.instance.appointments]
          ..sort((a, b) => a.date.compareTo(b.date));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Jadwal Kontrol Kesehatan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 2),

            const Text(
              'Kelola jadwal pemeriksaan kesehatan Anda.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),

            const SizedBox(height: 16),

            Expanded(
              child: appointments.isEmpty
                  ? _buildEmptyState(
                      icon: Icons.calendar_month_outlined,
                      message: 'Belum ada jadwal kontrol',
                      subtitle: 'Tambahkan jadwal pemeriksaan kesehatan Anda.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 12),
                      itemCount: appointments.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final appointment = appointments[index];

                        return _AppointmentCard(
                          day: '${appointment.date.day}',
                          monthYear:
                              '${_monthNames[appointment.date.month - 1]} '
                              '${appointment.date.year}',
                          doctor: appointment.doctor,
                          hospital: appointment.hospital,
                          dayAndTime:
                              '${_getDayName(appointment.date)} • '
                              '${appointment.time}',
                          location: appointment.location,
                          note: appointment.note,
                        );
                      },
                    ),
            ),

            _buildPrimaryButton(
              icon: Icons.add_rounded,
              title: 'Tambah Jadwal Kontrol',
              onPressed: _openAddAppointment,
            ),

            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  /// Nama hari lengkap (Senin..Minggu) dari [date].
  String _getDayName(DateTime date) {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

    return days[date.weekday - 1];
  }

  // ===================================================
  // EMPTY STATE
  // ===================================================

  /// Tampilan daftar kosong. [icon] ikon, [message] judul, [subtitle]
  /// keterangan tambahan.
  Widget _buildEmptyState({
    required IconData icon,
    required String message,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _IconBadge(
              icon: icon,
              color: AppColors.textMuted,
              background: AppColors.border.withValues(alpha: 0.6),
              size: 64,
              iconSize: 32,
              radius: 20,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===================================================
  // TOMBOL UTAMA
  // ===================================================

  /// Tombol utama lebar penuh di bagian bawah. [icon] ikon, [title] label,
  /// [onPressed] aksi saat ditekan.
  Widget _buildPrimaryButton({
    required IconData icon,
    required String title,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 22),
        label: Text(
          title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        style: _filledButtonStyle(),
      ),
    );
  }

  // ===================================================
  // NAVIGASI FORM
  // ===================================================

  /// Membuka form tambah jadwal obat. Bila belum ada obat aktif, menampilkan
  /// pesan dan tidak membuka form.
  Future<void> _openAddMedicineSchedule() async {
    if (AppData.instance.medicines
        .where((medicine) => medicine.isActive)
        .isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Tambahkan obat aktif terlebih dahulu di halaman Obat Saya.',
          ),
        ),
      );
      return;
    }

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => TambahJadwalObatPage(selectedDate: _selectedDate),
      ),
    );

    if (result == true && mounted) {
      setState(() {});
    }
  }

  /// Membuka form tambah jadwal kontrol dan memuat ulang data bila berhasil.
  Future<void> _openAddAppointment() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const TambahJadwalKontrolPage()),
    );

    // addAppointment pada AppData sudah melakukan fetchAllData().
    // Refresh tambahan hanya dilakukan bila form berhasil menyimpan.
    if (result == true && mounted) {
      await AppData.instance.fetchAllData();
    }
  }
}

// =====================================================
// HALAMAN TAMBAH JADWAL OBAT
// =====================================================

/// Form tambah jadwal obat, atau edit bila [schedule] diberikan.
///
/// [selectedDate] adalah tanggal awal yang ditampilkan di form.
class TambahJadwalObatPage extends StatefulWidget {
  final DateTime selectedDate;
  final MedicineSchedule? schedule;

  const TambahJadwalObatPage({
    super.key,
    required this.selectedDate,
    this.schedule,
  });

  @override
  State<TambahJadwalObatPage> createState() => _TambahJadwalObatPageState();
}

class _TambahJadwalObatPageState extends State<TambahJadwalObatPage> {
  final _formKey = GlobalKey<FormState>();

  int? _selectedMedicineId;

  final _dosageController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  @override
  void initState() {
    super.initState();

    _selectedDate = widget.schedule?.date ?? widget.selectedDate;

    final medicines = AppData.instance.medicines
        .where((medicine) => medicine.isActive)
        .toList();

    if (widget.schedule != null) {
      _selectedMedicineId = widget.schedule!.medicineId;
      _dosageController.text = widget.schedule!.dosage;
      _selectedTime = _parseTime(widget.schedule!.time);
    } else if (medicines.isNotEmpty) {
      _selectedMedicineId = medicines.first.id;
      _dosageController.text = medicines.first.dosage;
    }
  }

  @override
  void dispose() {
    _dosageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final medicines = AppData.instance.medicines
        .where((medicine) => medicine.isActive)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: CustomPageTitle(
        title: widget.schedule == null ? 'Tambah Jadwal' : 'Edit Jadwal',
        showBackButton: true,
      ),
      body: PageBody(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const _FormLabel('Pilih Obat *'),

              DropdownButtonFormField<int>(
                initialValue: _selectedMedicineId,
                isExpanded: true,
                decoration: _buildInputDecoration(
                  hint: 'Pilih obat dari Obat Saya',
                ),
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                  fontFamily: 'Poppins',
                ),
                borderRadius: BorderRadius.circular(AppRadius.control),
                items: medicines.map((medicine) {
                  return DropdownMenuItem<int>(
                    value: medicine.id,
                    child: Text(medicine.name, overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedMedicineId = value;

                    final medicine = AppData.instance.getMedicineById(value!);

                    _dosageController.text = medicine?.dosage ?? '';
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Pilih obat terlebih dahulu';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              const _FormLabel('Dosis Konsumsi *'),

              TextFormField(
                controller: _dosageController,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
                decoration: _buildInputDecoration(hint: 'Contoh: 1 tablet'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Dosis konsumsi wajib diisi';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              const _FormLabel('Tanggal Konsumsi *'),

              _PickerField(
                icon: Icons.calendar_month_outlined,
                value: _selectedDate == null
                    ? 'Pilih tanggal'
                    : _formatLongDate(_selectedDate!),
                isPlaceholder: _selectedDate == null,
                onTap: _pickDate,
              ),

              const SizedBox(height: 16),

              const _FormLabel('Waktu Konsumsi *'),

              _PickerField(
                icon: Icons.access_time_rounded,
                value: _selectedTime == null
                    ? 'Pilih waktu konsumsi'
                    : _selectedTime!.format(context),
                isPlaceholder: _selectedTime == null,
                onTap: _pickTime,
              ),

              const SizedBox(height: 16),

              const _InfoNote(
                message: 'Atur dosis dan waktu berdasarkan petunjuk dokter atau apoteker.',
              ),

              const SizedBox(height: 28),

              SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed: _saveSchedule,
                  style: _filledButtonStyle(),
                  child: const Text(
                    'Simpan Jadwal',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------
  // PILIH TANGGAL
  // ---------------------------------------------------

  /// Menampilkan date picker dan menyimpan tanggal konsumsi yang dipilih.
  Future<void> _pickDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 5),
      builder: _pickerThemeBuilder,
    );

    if (picked != null) {
      setState(() {
        _selectedDate = DateUtils.dateOnly(picked);
      });
    }
  }

  // ---------------------------------------------------
  // PILIH WAKTU
  // ---------------------------------------------------

  /// Menampilkan time picker dan menyimpan waktu konsumsi yang dipilih.
  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: _pickerThemeBuilder,
    );

    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  // ---------------------------------------------------
  // SIMPAN JADWAL OBAT (PERBAIKAN: pakai async & await)
  // ---------------------------------------------------

  /// Memvalidasi form lalu menambah atau memperbarui jadwal obat. Menutup
  /// halaman dengan hasil `true` bila berhasil.
  Future<void> _saveSchedule() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Tanggal dan waktu harus dipilih.'),
        ),
      );
      return;
    }

    final time =
        '${_selectedTime!.hour.toString().padLeft(2, '0')}:'
        '${_selectedTime!.minute.toString().padLeft(2, '0')}';

    try {
      if (widget.schedule == null) {
        // Tambah jadwal baru.
        await AppData.instance.addMedicineSchedule(
          medicineId: _selectedMedicineId!,
          time: time,
          dosage: _dosageController.text.trim(),
          date: _selectedDate!,
        );
      } else {
        // Edit jadwal yang sudah ada.
        // AppData perlu menyediakan updateMedicineSchedule().
        await AppData.instance.updateMedicineSchedule(
          scheduleId: widget.schedule!.id,
          medicineId: _selectedMedicineId!,
          time: time,
          dosage: _dosageController.text.trim(),
          date: _selectedDate!,
        );
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.danger,
            content: Text('Jadwal gagal disimpan: $e'),
          ),
        );
      }
    }
  }

  /// Mengubah teks "HH:mm" menjadi [TimeOfDay]; `null` bila format tidak valid.
  TimeOfDay? _parseTime(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return null;
    }

    return TimeOfDay(hour: hour, minute: minute);
  }
}

// =====================================================
// HALAMAN TAMBAH JADWAL KONTROL
// =====================================================

/// Form tambah jadwal kontrol kesehatan (dokter, tempat, tanggal, waktu).
class TambahJadwalKontrolPage extends StatefulWidget {
  const TambahJadwalKontrolPage({super.key});

  @override
  State<TambahJadwalKontrolPage> createState() =>
      _TambahJadwalKontrolPageState();
}

class _TambahJadwalKontrolPageState extends State<TambahJadwalKontrolPage> {
  final _formKey = GlobalKey<FormState>();

  final _doctorController = TextEditingController();
  final _hospitalController = TextEditingController();
  final _locationController = TextEditingController();
  final _noteController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isSaving = false;

  @override
  void dispose() {
    _doctorController.dispose();
    _hospitalController.dispose();
    _locationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const CustomPageTitle(
        title: 'Tambah Jadwal Kontrol',
        showBackButton: true,
      ),
      body: PageBody(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const _FormLabel('Nama Dokter *'),

              _buildTextField(
                controller: _doctorController,
                hint: 'Contoh: Dr. Andi Pratama',
              ),

              const SizedBox(height: 16),

              const _FormLabel('Rumah Sakit / Klinik *'),

              _buildTextField(
                controller: _hospitalController,
                hint: 'Contoh: RS Sehat Jaya',
              ),

              const SizedBox(height: 16),

              const _FormLabel('Lokasi *'),

              _buildTextField(
                controller: _locationController,
                hint: 'Contoh: Padang, Sumatera Barat',
              ),

              const SizedBox(height: 16),

              const _FormLabel('Tanggal Kontrol *'),

              _PickerField(
                icon: Icons.calendar_month_outlined,
                value: _selectedDate == null
                    ? 'Pilih tanggal kontrol'
                    : _formatLongDate(_selectedDate!),
                isPlaceholder: _selectedDate == null,
                onTap: _pickDate,
              ),

              const SizedBox(height: 16),

              const _FormLabel('Waktu Kontrol *'),

              _PickerField(
                icon: Icons.access_time_rounded,
                value: _selectedTime == null
                    ? 'Pilih waktu kontrol'
                    : _selectedTime!.format(context),
                isPlaceholder: _selectedTime == null,
                onTap: _pickTime,
              ),

              const SizedBox(height: 16),

              const _FormLabel('Catatan (Opsional)'),

              TextFormField(
                controller: _noteController,
                maxLines: 3,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
                decoration: _buildInputDecoration(
                  hint: 'Tambahkan catatan pemeriksaan...',
                ),
              ),

              const SizedBox(height: 28),

              SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed: _isSaving ? null : _saveAppointment,
                  style: _filledButtonStyle(),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Text(
                          'Simpan Jadwal Kontrol',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------
  // PILIH TANGGAL KONTROL
  // ---------------------------------------------------

  /// Menampilkan date picker (mulai hari ini) untuk tanggal kontrol.
  Future<void> _pickDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
      builder: _pickerThemeBuilder,
    );

    if (picked != null) {
      setState(() {
        _selectedDate = DateUtils.dateOnly(picked);
      });
    }
  }

  // ---------------------------------------------------
  // PILIH WAKTU KONTROL
  // ---------------------------------------------------

  /// Menampilkan time picker untuk waktu kontrol.
  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: _pickerThemeBuilder,
    );

    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  // ---------------------------------------------------
  // SIMPAN JADWAL KONTROL (PERBAIKAN: pakai async & await)
  // ---------------------------------------------------

  /// Memvalidasi form (termasuk tanggal tidak boleh lewat) lalu menyimpan
  /// jadwal kontrol. Menutup halaman dengan hasil `true` bila berhasil.
  Future<void> _saveAppointment() async {
    // Mencegah penyimpanan berulang ketika tombol ditekan beberapa kali.
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Tanggal dan waktu kontrol harus dipilih.'),
        ),
      );
      return;
    }

    // Pastikan tanggal kontrol bukan tanggal yang sudah lewat.
    final today = DateUtils.dateOnly(DateTime.now());
    final appointmentDate = DateUtils.dateOnly(_selectedDate!);

    if (appointmentDate.isBefore(today)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Tanggal kontrol tidak boleh sebelum hari ini.'),
        ),
      );
      return;
    }

    final time =
        '${_selectedTime!.hour.toString().padLeft(2, '0')}:'
        '${_selectedTime!.minute.toString().padLeft(2, '0')}';

    setState(() {
      _isSaving = true;
    });

    try {
      // Tunggu sampai proses insert dan refresh data selesai.
      await AppData.instance.addAppointment(
        doctor: _doctorController.text.trim(),
        hospital: _hospitalController.text.trim(),
        location: _locationController.text.trim(),
        date: appointmentDate,
        time: time,
        note: _noteController.text.trim(),
      );

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.danger,
            content: Text('Jadwal kontrol gagal disimpan: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  // ---------------------------------------------------
  // WIDGET FORM
  // ---------------------------------------------------

  /// Field teks wajib isi. [controller] pengendali teks, [hint] placeholder.
  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
  }) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
      decoration: _buildInputDecoration(hint: hint),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Bagian ini wajib diisi';
        }
        return null;
      },
    );
  }
}

// =====================================================
// STYLE DAN HELPER BERSAMA
// =====================================================

/// Format tanggal panjang untuk field form, contoh: `18 Desember 2026`.
String _formatLongDate(DateTime date) {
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

/// Membungkus date/time picker agar memakai warna utama aplikasi.
Widget _pickerThemeBuilder(BuildContext context, Widget? child) {
  return Theme(
    data: Theme.of(context).copyWith(
      colorScheme: const ColorScheme.light(primary: AppColors.primaryDark),
    ),
    child: child!,
  );
}

/// Dekorasi input seragam untuk semua field form.
///
/// [hint] placeholder. Fokus ditandai border primary yang lebih tebal.
InputDecoration _buildInputDecoration({required String hint}) {
  OutlineInputBorder border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    filled: true,
    fillColor: AppColors.surface,
    border: border(AppColors.border),
    enabledBorder: border(AppColors.border),
    focusedBorder: border(AppColors.primary, 1.5),
    errorBorder: border(AppColors.danger),
    focusedErrorBorder: border(AppColors.danger, 1.5),
  );
}

/// Gaya tombol utama (isi solid [AppColors.primaryDark], tanpa shadow).
ButtonStyle _filledButtonStyle() {
  return FilledButton.styleFrom(
    backgroundColor: AppColors.primaryDark,
    disabledBackgroundColor: AppColors.primaryDark.withAlpha(150),
    foregroundColor: Colors.white,
    disabledForegroundColor: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
    ),
  );
}

// =====================================================
// KOMPONEN REUSABLE
// =====================================================

/// Label di atas field form.
class _FormLabel extends StatelessWidget {
  final String label;

  const _FormLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Field pemilih (tanggal/waktu) yang tampil seperti input teks.
///
/// [icon] ikon kiri, [value] teks yang ditampilkan, [isPlaceholder] true bila
/// belum ada pilihan (teks diredam), [onTap] membuka picker.
class _PickerField extends StatelessWidget {
  final IconData icon;
  final String value;
  final bool isPlaceholder;
  final VoidCallback onTap;

  const _PickerField({
    required this.icon,
    required this.value,
    required this.onTap,
    this.isPlaceholder = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryDark, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  color: isPlaceholder
                      ? AppColors.textMuted
                      : AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

/// Kotak catatan informasi dengan ikon (latar primary lembut).
class _InfoNote extends StatelessWidget {
  final String message;

  const _InfoNote({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.primaryDark,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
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
    this.size = 44,
    this.iconSize = 24,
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

/// Satu hari pada kalender mingguan: nama hari singkat dan tanggal.
///
/// [isSelected] memberi latar solid; [onTap] dipanggil saat diketuk.
class _CalendarDay extends StatelessWidget {
  final String dayName;
  final int dayNumber;
  final bool isSelected;
  final VoidCallback onTap;

  const _CalendarDay({
    required this.dayName,
    required this.dayNumber,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.primaryDark : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.control),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Column(
            children: [
              Text(
                dayName,
                style: TextStyle(
                  fontSize: 12,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$dayNumber',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu baris jadwal obat: jam di kiri, kartu berisi nama, dosis, dan tombol
/// konfirmasi di kanan.
///
/// [onTap] membuka form edit, [onToggle] mengubah status sudah diminum.
/// Saat [isTaken] true, kartu diberi tint primary lembut.
class _MedicineScheduleRow extends StatelessWidget {
  final String time;
  final String name;
  final String dosage;
  final bool isTaken;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  const _MedicineScheduleRow({
    required this.time,
    required this.name,
    required this.dosage,
    required this.isTaken,
    required this.onTap,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 56,
          child: Text(
            time,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),

        Expanded(
          child: Material(
            color: isTaken ? AppColors.primarySoft : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.card),
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(
                    color: isTaken ? AppColors.primarySoft : AppColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            dosage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),

                    IconButton(
                      tooltip: isTaken
                          ? 'Batalkan konfirmasi'
                          : 'Konfirmasi konsumsi',
                      onPressed: onToggle,
                      style: IconButton.styleFrom(
                        backgroundColor: isTaken
                            ? AppColors.primaryDark
                            : AppColors.surface,
                        foregroundColor: isTaken
                            ? Colors.white
                            : AppColors.textMuted,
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
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartu jadwal kontrol: blok tanggal di kiri, detail dokter dan lokasi di
/// kanan.
///
/// [day] angka tanggal, [monthYear] bulan dan tahun singkat, [dayAndTime]
/// nama hari dan jam. [note] ditampilkan hanya bila tidak kosong.
class _AppointmentCard extends StatelessWidget {
  final String day;
  final String monthYear;
  final String doctor;
  final String hospital;
  final String dayAndTime;
  final String location;
  final String note;

  const _AppointmentCard({
    required this.day,
    required this.monthYear,
    required this.doctor,
    required this.hospital,
    required this.dayAndTime,
    required this.location,
    required this.note,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Column(
              children: [
                Text(
                  day,
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 22,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  monthYear,
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doctor,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  hospital,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      size: 16,
                      color: AppColors.primaryDark,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        dayAndTime,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        location,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),

                if (note.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    note,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
