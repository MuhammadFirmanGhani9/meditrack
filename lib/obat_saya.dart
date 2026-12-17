import 'package:flutter/material.dart';

import 'widget.dart';
import 'app_data.dart';
import 'main.dart' show AppColors, AppRadius;

/// Warna utama aplikasi. Dipertahankan agar referensi dari file lain tetap
/// berfungsi; nilainya mengikuti [AppColors.primary].
const Color primaryColor = AppColors.primary;

// =====================================================
// HALAMAN OBAT SAYA
// =====================================================

/// Halaman daftar obat: tab Aktif/Selesai, pencarian, dan tombol tambah obat.
class ObatSayaPage extends StatefulWidget {
  const ObatSayaPage({super.key});

  @override
  State<ObatSayaPage> createState() => _ObatSayaPageState();
}

class _ObatSayaPageState extends State<ObatSayaPage> {
  static const double _maxContentWidth = 640;

  int _selectedTab = 0;
  String _searchQuery = '';

  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomPageTitle(title: 'Obat Saya', showBackButton: false),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ListenableBuilder(
                listenable: AppData.instance,
                builder: (context, child) {
                  final medicines = AppData.instance.medicines;

                  final activeMedicines = medicines
                      .where((medicine) => medicine.isActive)
                      .toList();

                  final completedMedicines = medicines
                      .where((medicine) => !medicine.isActive)
                      .toList();

                  final selectedMedicines = _selectedTab == 0
                      ? activeMedicines
                      : completedMedicines;

                  final filteredMedicines = selectedMedicines
                      .where(
                        (medicine) => medicine.name.toLowerCase().contains(
                          _searchQuery.toLowerCase(),
                        ),
                      )
                      .toList();

                  return Column(
                    children: [
                      const SizedBox(height: 12),

                      // TAB AKTIF DAN SELESAI
                      _buildTabToggle(
                        activeCount: activeMedicines.length,
                        completedCount: completedMedicines.length,
                      ),

                      const SizedBox(height: 16),

                      // SEARCH BAR
                      _buildSearchBar(),

                      const SizedBox(height: 16),

                      // DAFTAR OBAT
                      Expanded(
                        child: filteredMedicines.isEmpty
                            ? _buildEmptyState()
                            : ListView.separated(
                                padding: const EdgeInsets.only(bottom: 12),
                                itemCount: filteredMedicines.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final medicine = filteredMedicines[index];

                                  return _MedicineCard(
                                    medicine: medicine,
                                    stockUnit: _getStockUnit(medicine.type),
                                    onTap: () =>
                                        _openEditMedicinePage(medicine),
                                  );
                                },
                              ),
                      ),

                      // TOMBOL TAMBAH OBAT
                      _buildPrimaryButton(),

                      const SizedBox(height: 16),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ===================================================
  // SEARCH BAR
  // ===================================================

  /// Kolom pencarian obat; tombol hapus muncul saat ada teks.
  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onChanged: (value) {
        setState(() {
          _searchQuery = value;
        });
      },
      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
      decoration: _buildInputDecoration(
        hint: 'Cari obat...',
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.textMuted,
        ),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(Icons.close_rounded, size: 20),
                color: AppColors.textSecondary,
                onPressed: () {
                  _searchController.clear();

                  setState(() {
                    _searchQuery = '';
                  });
                },
              )
            : null,
      ),
    );
  }

  // ===================================================
  // TAB AKTIF DAN SELESAI
  // ===================================================

  /// Segmented control dua tab (Aktif / Selesai) beserta jumlah obat.
  ///
  /// [activeCount] jumlah obat aktif, [completedCount] jumlah obat selesai.
  Widget _buildTabToggle({
    required int activeCount,
    required int completedCount,
  }) {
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
          _buildTabItem('Aktif ($activeCount)', 0),
          _buildTabItem('Selesai ($completedCount)', 1),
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
  // SATUAN STOK OBAT
  // ===================================================

  /// Mengembalikan satuan stok berdasarkan bentuk obat [type].
  String _getStockUnit(String type) {
    switch (type) {
      case 'Sirup':
        return 'botol';

      case 'Kapsul':
        return 'kapsul';

      case 'Tablet':
        return 'tablet';

      default:
        return 'unit';
    }
  }

  // ===================================================
  // KONDISI DATA KOSONG
  // ===================================================

  /// Tampilan saat daftar kosong: hasil pencarian nihil atau belum ada data.
  Widget _buildEmptyState() {
    final isSearching = _searchQuery.isNotEmpty;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            _IconBadge(
              icon: isSearching
                  ? Icons.search_off_rounded
                  : Icons.medication_outlined,
              color: AppColors.textMuted,
              background: AppColors.border.withValues(alpha: 0.6),
              size: 64,
              iconSize: 32,
              radius: 20,
            ),

            const SizedBox(height: 16),

            Text(
              isSearching
                  ? 'Obat tidak ditemukan'
                  : _selectedTab == 0
                  ? 'Belum ada obat aktif'
                  : 'Belum ada obat yang selesai',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),

            if (!isSearching && _selectedTab == 0) ...[
              const SizedBox(height: 4),

              const Text(
                'Tekan Tambah Obat untuk memulai.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ===================================================
  // TOMBOL TAMBAH OBAT
  // ===================================================

  /// Tombol utama "Tambah Obat" di bagian bawah halaman.
  Widget _buildPrimaryButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: FilledButton.icon(
        onPressed: _openAddMedicinePage,
        icon: const Icon(Icons.add_rounded, size: 22),
        label: const Text(
          'Tambah Obat',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        style: _filledButtonStyle(),
      ),
    );
  }

  // ===================================================
  // NAVIGASI TAMBAH OBAT
  // ===================================================

  /// Membuka form tambah obat.
  Future<void> _openAddMedicinePage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const TambahObatPage()),
    );
  }

  // ===================================================
  // NAVIGASI EDIT OBAT
  // ===================================================

  /// Membuka form edit untuk [medicine].
  Future<void> _openEditMedicinePage(Medicine medicine) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TambahObatPage(medicine: medicine),
      ),
    );
  }
}

// =====================================================
// HALAMAN FORM TAMBAH DAN EDIT OBAT
// =====================================================

/// Form tambah obat baru, atau edit bila [medicine] diberikan.
class TambahObatPage extends StatefulWidget {
  final Medicine? medicine;

  const TambahObatPage({super.key, this.medicine});

  @override
  State<TambahObatPage> createState() => _TambahObatPageState();
}

class _TambahObatPageState extends State<TambahObatPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();
  final _usageController = TextEditingController();
  final _stockController = TextEditingController();
  final _minimumStockController = TextEditingController();

  String _selectedType = 'Tablet';

  bool _isLoading = false;

  bool get _isEditMode => widget.medicine != null;

  // ===================================================
  // INIT STATE
  // ===================================================

  @override
  void initState() {
    super.initState();

    final medicine = widget.medicine;

    // Isi form jika sedang mengedit obat.
    if (medicine != null) {
      _nameController.text = medicine.name;
      _dosageController.text = medicine.dosage;
      _usageController.text = medicine.usage;

      _stockController.text = medicine.stock.toString();

      _minimumStockController.text = medicine.minimumStock.toString();

      _selectedType = medicine.type;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _usageController.dispose();
    _stockController.dispose();
    _minimumStockController.dispose();

    super.dispose();
  }

  // ===================================================
  // BUILD HALAMAN FORM
  // ===================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,

      appBar: CustomPageTitle(
        title: _isEditMode ? 'Edit Obat' : 'Tambah Obat',
        showBackButton: true,
      ),

      body: PageBody(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // AREA FOTO OBAT
              _buildPhotoPlaceholder(),

              const SizedBox(height: 24),

              // NAMA OBAT
              const _FormLabel('Nama Obat *'),

              _buildTextField(
                controller: _nameController,
                hint: 'Contoh: Amlodipine 5 mg',
                validatorMessage: 'Nama obat wajib diisi',
              ),

              const SizedBox(height: 16),

              // BENTUK OBAT
              const _FormLabel('Bentuk Obat *'),

              DropdownButtonFormField<String>(
                initialValue: _selectedType,
                decoration: _buildInputDecoration(hint: 'Pilih bentuk obat'),
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                  fontFamily: 'Poppins',
                ),
                borderRadius: BorderRadius.circular(AppRadius.control),
                items: const [
                  DropdownMenuItem(value: 'Tablet', child: Text('Tablet')),
                  DropdownMenuItem(value: 'Kapsul', child: Text('Kapsul')),
                  DropdownMenuItem(value: 'Sirup', child: Text('Sirup')),
                  DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedType = value;
                    });
                  }
                },
              ),

              const SizedBox(height: 16),

              // DOSIS
              const _FormLabel('Dosis *'),

              _buildTextField(
                controller: _dosageController,
                hint: 'Contoh: 5 mg',
                validatorMessage: 'Dosis wajib diisi',
              ),

              const SizedBox(height: 16),

              // ATURAN PENGGUNAAN
              const _FormLabel('Aturan Penggunaan *'),

              _buildTextField(
                controller: _usageController,
                hint: 'Contoh: 1 tablet setelah makan',
                validatorMessage: 'Aturan penggunaan wajib diisi',
                maxLines: 2,
              ),

              const SizedBox(height: 16),

              // STOK OBAT
              _FormLabel(_isEditMode ? 'Stok Saat Ini *' : 'Stok Awal *'),

              _buildTextField(
                controller: _stockController,
                hint: 'Contoh: 30',
                keyboardType: TextInputType.number,
                validatorMessage: 'Stok wajib diisi',
              ),

              const SizedBox(height: 16),

              // BATAS MINIMUM
              const _FormLabel('Batas Minimum Stok *'),

              _buildTextField(
                controller: _minimumStockController,
                hint: 'Contoh: 10',
                keyboardType: TextInputType.number,
                validatorMessage: 'Batas minimum stok wajib diisi',
              ),

              const SizedBox(height: 8),

              const Text(
                'Batas minimum digunakan sebagai '
                'peringatan saat stok obat menipis.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),

              const SizedBox(height: 28),

              // TOMBOL SIMPAN
              SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed: _isLoading ? null : _saveMedicine,
                  style: _filledButtonStyle(),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          _isEditMode ? 'Simpan Perubahan' : 'Simpan Obat',
                          style: const TextStyle(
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

  // ===================================================
  // AREA FOTO OBAT
  // ===================================================

  /// Placeholder foto obat (fitur belum tersedia).
  Widget _buildPhotoPlaceholder() {
    return Container(
      height: 112,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.medication_outlined,
            color: AppColors.primaryDark,
            size: 30,
          ),

          SizedBox(height: 8),

          Text(
            'Foto Obat',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),

          Text(
            'Opsional - belum tersedia',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ===================================================
  // TEXT FIELD FORM
  // ===================================================

  /// Field teks dengan validasi wajib isi.
  ///
  /// [controller] pengendali teks, [hint] placeholder, [validatorMessage] pesan
  /// saat kosong. Untuk [keyboardType] angka, nilai harus bilangan bulat >= 0.
  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    String? validatorMessage,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
      decoration: _buildInputDecoration(hint: hint),

      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return validatorMessage ?? 'Bagian ini wajib diisi';
        }

        if (keyboardType == TextInputType.number) {
          final number = int.tryParse(value.trim());

          if (number == null || number < 0) {
            return 'Masukkan angka yang valid';
          }
        }

        return null;
      },
    );
  }

  // ===================================================
  // SIMPAN OBAT (TAMBAH / EDIT)
  // ===================================================

  /// Memvalidasi form lalu menyimpan obat (tambah atau perbarui) dan menutup
  /// halaman bila berhasil.
  Future<void> _saveMedicine() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final stock = int.parse(_stockController.text.trim());

    final minimumStock = int.parse(_minimumStockController.text.trim());

    setState(() {
      _isLoading = true;
    });

    try {
      if (_isEditMode) {
        // UPDATE OBAT YANG SUDAH ADA
        await AppData.instance.updateMedicine(
          id: widget.medicine!.id,
          name: _nameController.text.trim(),
          type: _selectedType,
          dosage: _dosageController.text.trim(),
          usage: _usageController.text.trim(),
          stock: stock,
          minimumStock: minimumStock,
        );
      } else {
        // TAMBAH OBAT BARU
        await AppData.instance.addMedicine(
          name: _nameController.text.trim(),
          type: _selectedType,
          dosage: _dosageController.text.trim(),
          usage: _usageController.text.trim(),
          stock: stock,
          minimumStock: minimumStock,
        );
      }

      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);

        Navigator.pop(context);

        messenger.showSnackBar(
          SnackBar(
            content: Text(
              _isEditMode
                  ? 'Data obat berhasil diperbarui.'
                  : 'Obat berhasil ditambahkan.',
            ),
            backgroundColor: AppColors.primaryDark,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan obat: $e'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}

// =====================================================
// STYLE BERSAMA
// =====================================================

/// Dekorasi input seragam untuk kolom pencarian dan semua field form.
///
/// [hint] placeholder; [prefixIcon] dan [suffixIcon] opsional. Fokus ditandai
/// dengan border primary yang lebih tebal.
InputDecoration _buildInputDecoration({
  required String hint,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) {
  OutlineInputBorder border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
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
    foregroundColor: Colors.white,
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

/// Kartu satu obat: ikon, nama, bentuk, dosis, stok, dan status.
///
/// [medicine] data obat, [stockUnit] satuan stok (mis. "tablet"), [onTap]
/// dipanggil saat kartu diketuk (membuka form edit).
class _MedicineCard extends StatelessWidget {
  final Medicine medicine;
  final String stockUnit;
  final VoidCallback onTap;

  const _MedicineCard({
    required this.medicine,
    required this.stockUnit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isLowStock = medicine.stock <= medicine.minimumStock;
    final isOutOfStock = medicine.stock <= 0;

    final stockColor = isOutOfStock
        ? AppColors.danger
        : isLowStock
        ? AppColors.warning
        : AppColors.textSecondary;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ICON OBAT (oranye bila stok menipis)
              _IconBadge(
                icon: Icons.medication_outlined,
                color: isLowStock ? AppColors.warning : AppColors.primaryDark,
                background: isLowStock
                    ? AppColors.warningSoft
                    : AppColors.primarySoft,
              ),

              const SizedBox(width: 12),

              // INFORMASI OBAT
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medicine.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),

                    const SizedBox(height: 2),

                    Text(
                      '${medicine.type} • Dosis: ${medicine.dosage}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      isOutOfStock
                          ? 'Stok habis'
                          : 'Stok: ${medicine.stock} $stockUnit',
                      style: TextStyle(
                        fontSize: 12,
                        color: stockColor,
                        fontWeight: isLowStock
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),

                    if (isLowStock && !isOutOfStock)
                      Text(
                        'Stok menipis',
                        style: TextStyle(fontSize: 12, color: stockColor),
                      ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // STATUS OBAT
              _StatusChip(isActive: medicine.isActive),

              const SizedBox(width: 2),

              // PENANDA BISA DIEDIT
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lencana status obat: "Aktif" (hijau lembut) atau "Selesai" (abu-abu).
class _StatusChip extends StatelessWidget {
  final bool isActive;

  const _StatusChip({required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? AppColors.primarySoft : AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive ? AppColors.primarySoft : AppColors.border,
        ),
      ),
      child: Text(
        isActive ? 'Aktif' : 'Selesai',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isActive ? AppColors.primaryDark : AppColors.textSecondary,
        ),
      ),
    );
  }
}
