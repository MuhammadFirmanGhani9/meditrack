import 'package:flutter/material.dart';

import 'widget.dart';
import 'app_data.dart';

const Color primaryColor = Color(0xFF1E9E8E);

// =====================================================
// HALAMAN OBAT SAYA
// =====================================================

class ObatSayaPage extends StatefulWidget {
  const ObatSayaPage({super.key});

  @override
  State<ObatSayaPage> createState() => _ObatSayaPageState();
}

class _ObatSayaPageState extends State<ObatSayaPage> {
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
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const CustomPageTitle(title: 'Obat Saya', showBackButton: false),
      body: SafeArea(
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

                  const SizedBox(height: 18),

                  // SEARCH BAR
                  _buildSearchBar(),

                  const SizedBox(height: 16),

                  // DAFTAR OBAT
                  Expanded(
                    child: filteredMedicines.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                            padding: const EdgeInsets.only(bottom: 12),
                            itemCount: filteredMedicines.length,
                            itemBuilder: (context, index) {
                              return _buildMedicineCard(
                                medicine: filteredMedicines[index],
                              );
                            },
                          ),
                  ),

                  // TOMBOL TAMBAH OBAT
                  _buildPrimaryButton(),

                  const SizedBox(height: 12),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // ===================================================
  // SEARCH BAR
  // ===================================================

  Widget _buildSearchBar() {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Colors.grey.shade200),
    );

    return TextField(
      controller: _searchController,
      onChanged: (value) {
        setState(() {
          _searchQuery = value;
        });
      },
      decoration: InputDecoration(
        hintText: 'Cari obat...',
        hintStyle: TextStyle(color: Colors.grey[500], fontSize: 13),
        prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  _searchController.clear();

                  setState(() {
                    _searchQuery = '';
                  });
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: primaryColor, width: 1.5),
        ),
      ),
    );
  }

  // ===================================================
  // TAB AKTIF DAN SELESAI
  // ===================================================

  Widget _buildTabToggle({
    required int activeCount,
    required int completedCount,
  }) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          _buildTabItem('Aktif ($activeCount)', 0),
          _buildTabItem('Selesai ($completedCount)', 1),
        ],
      ),
    );
  }

  Widget _buildTabItem(String title, int index) {
    final isSelected = _selectedTab == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTab = index;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? primaryColor : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Text(
            title,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey[700],
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  // ===================================================
  // KARTU OBAT
  // ===================================================

  Widget _buildMedicineCard({required Medicine medicine}) {
    final isLowStock = medicine.stock <= medicine.minimumStock;

    final isOutOfStock = medicine.stock <= 0;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _openEditMedicinePage(medicine),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // ICON OBAT
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5F2),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                Icons.medication_outlined,
                color: isLowStock ? const Color(0xFFF5A623) : primaryColor,
                size: 24,
              ),
            ),

            const SizedBox(width: 10),

            // INFORMASI OBAT
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    medicine.name,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    medicine.type,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),

                  Text(
                    'Dosis: ${medicine.dosage}',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),

                  Text(
                    isOutOfStock
                        ? 'Stok habis'
                        : 'Stok: ${medicine.stock} '
                              '${_getStockUnit(medicine.type)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: isOutOfStock
                          ? Colors.red[700]
                          : isLowStock
                          ? Colors.orange[800]
                          : Colors.grey[600],
                      fontWeight: isLowStock
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),

                  if (isLowStock && !isOutOfStock)
                    Text(
                      'Stok menipis',
                      style: TextStyle(fontSize: 10, color: Colors.orange[800]),
                    ),
                ],
              ),
            ),

            const SizedBox(width: 6),

            // STATUS OBAT
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: medicine.isActive
                    ? primaryColor.withAlpha(25)
                    : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                medicine.isActive ? 'Aktif' : 'Selesai',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: medicine.isActive ? primaryColor : Colors.grey[700],
                ),
              ),
            ),

            const SizedBox(width: 6),

            // TOMBOL EDIT
            Icon(Icons.chevron_right, color: Colors.grey[400], size: 20),
          ],
        ),
      ),
    );
  }

  // ===================================================
  // SATUAN STOK OBAT
  // ===================================================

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

  Widget _buildEmptyState() {
    final isSearching = _searchQuery.isNotEmpty;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            Icon(
              isSearching
                  ? Icons.search_off_rounded
                  : Icons.medication_outlined,
              size: 55,
              color: Colors.grey[400],
            ),

            const SizedBox(height: 12),

            Text(
              isSearching
                  ? 'Obat tidak ditemukan'
                  : _selectedTab == 0
                  ? 'Belum ada obat aktif'
                  : 'Belum ada obat yang selesai',
              style: TextStyle(
                color: Colors.grey[700],
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),

            if (!isSearching && _selectedTab == 0) ...[
              const SizedBox(height: 5),

              Text(
                'Tekan Tambah Obat untuk memulai.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[500], fontSize: 12),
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

  Widget _buildPrimaryButton() {
    return SizedBox(
      width: double.infinity,
      height: 49,
      child: ElevatedButton.icon(
        onPressed: _openAddMedicinePage,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Tambah Obat',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
        ),
      ),
    );
  }

  // ===================================================
  // NAVIGASI TAMBAH OBAT
  // ===================================================

  Future<void> _openAddMedicinePage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const TambahObatPage()),
    );
  }

  // ===================================================
  // NAVIGASI EDIT OBAT
  // ===================================================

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
      backgroundColor: Colors.white,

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
              Container(
                height: 125,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF7F5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.medication_outlined,
                      color: primaryColor,
                      size: 32,
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Foto Obat',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    Text(
                      'Opsional - belum tersedia',
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // NAMA OBAT
              _buildLabel('Nama Obat *'),

              _buildTextField(
                controller: _nameController,
                hint: 'Contoh: Amlodipine 5 mg',
                validatorMessage: 'Nama obat wajib diisi',
              ),

              const SizedBox(height: 16),

              // BENTUK OBAT
              _buildLabel('Bentuk Obat *'),

              DropdownButtonFormField<String>(
                initialValue: _selectedType,
                decoration: _inputDecoration(hint: 'Pilih bentuk obat'),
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
              _buildLabel('Dosis *'),

              _buildTextField(
                controller: _dosageController,
                hint: 'Contoh: 5 mg',
                validatorMessage: 'Dosis wajib diisi',
              ),

              const SizedBox(height: 16),

              // ATURAN PENGGUNAAN
              _buildLabel('Aturan Penggunaan *'),

              _buildTextField(
                controller: _usageController,
                hint: 'Contoh: 1 tablet setelah makan',
                validatorMessage: 'Aturan penggunaan wajib diisi',
                maxLines: 2,
              ),

              const SizedBox(height: 16),

              // STOK OBAT
              _buildLabel(_isEditMode ? 'Stok Saat Ini *' : 'Stok Awal *'),

              _buildTextField(
                controller: _stockController,
                hint: 'Contoh: 30',
                keyboardType: TextInputType.number,
                validatorMessage: 'Stok wajib diisi',
              ),

              const SizedBox(height: 16),

              // BATAS MINIMUM
              _buildLabel('Batas Minimum Stok *'),

              _buildTextField(
                controller: _minimumStockController,
                hint: 'Contoh: 10',
                keyboardType: TextInputType.number,
                validatorMessage: 'Batas minimum stok wajib diisi',
              ),

              const SizedBox(height: 8),

              Text(
                'Batas minimum digunakan sebagai '
                'peringatan saat stok obat menipis.',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),

              const SizedBox(height: 28),

              // TOMBOL SIMPAN
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveMedicine,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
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
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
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
  // LABEL FORM
  // ===================================================

  Widget _buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
      ),
    );
  }

  // ===================================================
  // TEXT FIELD FORM
  // ===================================================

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
      decoration: _inputDecoration(hint: hint),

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
  // INPUT DECORATION
  // ===================================================

  InputDecoration _inputDecoration({required String hint}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(color: Colors.grey.shade300),
    );

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey[400], fontSize: 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
      filled: true,
      fillColor: Colors.white,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: primaryColor, width: 1.5),
      ),
    );
  }

  // ===================================================
  // SIMPAN OBAT (TAMBAH / EDIT)
  // ===================================================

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
            backgroundColor: primaryColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan obat: $e'),
            backgroundColor: Colors.red,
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
