import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'widget.dart';
import 'auth.dart'; 
import 'link.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  final Color primaryColor = const Color(0xFF1E9E8E);
  final _supabase = Supabase.instance.client;

  bool _isLoading = true;
  
  // Variabel untuk menampung data dari database
  String _name = 'Memuat...';
  String _email = '';
  String _phone = '-';
  String _birthDate = '-';
  String _gender = '-';
  String _joinedDate = '-';
  String _role = 'Pengguna MediTrack';
  
  // Variabel untuk data Partner (Relasi)
  bool _isLinked = false;
  String _partnerName = '';
  String _partnerEmail = '';
  String _partnerRole = '';

  // Variabel mentah untuk edit form
  DateTime? _rawBirthDate;

  // Pengaturan sementara
  bool _medicineReminder = true;
  bool _notificationEnabled = true;

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  // ===================================================
  // AMBIL DATA DARI TABEL PROFILES & RELATIONSHIPS
  // ===================================================
  Future<void> _fetchProfileData() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    try {
      // 1. Tarik data profil sendiri
      final data = await _supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single();

      // 2. Cari relasi yang statusnya 'active'
      final relations = await _supabase
          .from('care_relationships')
          .select()
          .eq('status', 'active')
          .or('caregiver_id.eq.${user.id},care_recipient_id.eq.${user.id}')
          .limit(1); // Asumsi 1 akun cuma bisa link ke 1 orang

      bool linked = false;
      String pName = '';
      String pEmail = '';
      String pRole = '';

      if (relations.isNotEmpty) {
        final rel = relations.first;
        // Cari ID pasangan (lawan dari ID kita)
        final partnerId = rel['caregiver_id'] == user.id 
            ? rel['care_recipient_id'] 
            : rel['caregiver_id'];

        // Tarik data profil pasangan
        final partnerData = await _supabase
            .from('profiles')
            .select()
            .eq('id', partnerId)
            .single();

        linked = true;
        pName = partnerData['name'] ?? 'Pengguna';
        pEmail = partnerData['email'] ?? '-';
        pRole = partnerData['role'] == 'caregiver' ? 'Caregiver' : 'Care Recipient';
      }

      if (mounted) {
        setState(() {
          _name = data['name'] ?? 'Pengguna';
          _email = user.email ?? '-';
          _phone = data['phone'] ?? '-';
          
          if (data['birth_date'] != null) {
            _rawBirthDate = DateTime.parse(data['birth_date']);
            _birthDate = '${_rawBirthDate!.day} ${_monthName(_rawBirthDate!.month)} ${_rawBirthDate!.year}';
          } else {
            _rawBirthDate = null;
            _birthDate = '-';
          }

          _gender = data['gender'] ?? '-';

          if (data['role'] == 'caregiver') {
            _role = 'Caregiver'; 
          } else if (data['role'] == 'care_recipient') {
            _role = 'Care Recipient';
          } else {
            _role = 'Pengguna';
          }

          if (data['created_at'] != null) {
            final joined = DateTime.parse(data['created_at']);
            _joinedDate = '${joined.day} ${_monthName(joined.month)} ${joined.year}';
          }

          // Set data partner
          _isLinked = linked;
          _partnerName = pName;
          _partnerEmail = pEmail;
          _partnerRole = pRole;
          
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching profile: $e');
      if (mounted) {
        setState(() {
          _name = 'Gagal memuat profil';
          _isLoading = false;
        });
      }
    }
  }

  String _monthName(int month) {
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: const CustomPageTitle(title: 'Profil', showBackButton: false),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const CustomPageTitle(title: 'Profil', showBackButton: false),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildProfileCard(),
              const SizedBox(height: 25),

              _buildSectionTitle('Informasi Akun'),
              const SizedBox(height: 12),
              _buildMenuCard([
                _buildMenuItem(
                  icon: Icons.person_outline,
                  title: 'Data Pribadi',
                  subtitle: 'Informasi identitas pengguna',
                  onTap: _showPersonalInfo,
                ),
                _buildMenuItem(
                  icon: Icons.link,
                  title: 'Hubungkan Akun',
                  subtitle: 'Cari dan hubungkan dengan pengguna lain',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => LinkPage(
                          currentUserRole: _role.toLowerCase() == 'caregiver' ? 'caregiver' : 'care_recipient',
                        ),
                      ),
                    ).then((_) {
                      _fetchProfileData(); // Refresh jika habis dari LinkPage
                    });
                  },
                ),
                _buildMenuItem(
                  icon: Icons.history,
                  title: 'Riwayat Aktivitas',
                  subtitle: 'Aktivitas penggunaan aplikasi',
                  onTap: () => _showComingSoon('Riwayat Aktivitas'),
                ),
              ]),

              const SizedBox(height: 24),

              _buildSectionTitle('Pengaturan'),
              const SizedBox(height: 12),
              _buildMenuCard([
                _buildSwitchItem(
                  icon: Icons.medication_outlined,
                  title: 'Pengingat Obat',
                  subtitle: 'Pengingat jadwal konsumsi obat',
                  value: _medicineReminder,
                  onChanged: (value) {
                    setState(() => _medicineReminder = value);
                  },
                ),
                _buildSwitchItem(
                  icon: Icons.notifications_outlined,
                  title: 'Notifikasi',
                  subtitle: 'Aktifkan pemberitahuan aplikasi',
                  value: _notificationEnabled,
                  onChanged: (value) {
                    setState(() => _notificationEnabled = value);
                  },
                ),
                _buildMenuItem(
                  icon: Icons.settings_outlined,
                  title: 'Pengaturan Aplikasi',
                  subtitle: 'Preferensi aplikasi MediTrack',
                  onTap: _showAppSettings,
                ),
              ]),

              const SizedBox(height: 24),

              _buildSectionTitle('Bantuan dan Informasi'),
              const SizedBox(height: 12),
              _buildMenuCard([
                _buildMenuItem(
                  icon: Icons.help_outline,
                  title: 'Pusat Bantuan',
                  subtitle: 'Panduan penggunaan MediTrack',
                  onTap: () => _showComingSoon('Pusat Bantuan'),
                ),
                _buildMenuItem(
                  icon: Icons.info_outline,
                  title: 'Tentang MediTrack',
                  subtitle: 'Informasi mengenai aplikasi',
                  onTap: _showAboutDialog,
                ),
              ]),

              const SizedBox(height: 24),
              _buildLogoutButton(),
              const SizedBox(height: 20),

              Center(
                child: Column(
                  children: [
                    Text(
                      'MediTrack',
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Versi 1.0.0',
                      style: TextStyle(color: Colors.grey[500], fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  // ===================================================
  // KARTU PROFIL PENGGUNA (BANNER)
  // ===================================================
  Widget _buildProfileCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: _isLinked
          // === JIKA TERHUBUNG (DIBAGI 2) ===
          ? IntrinsicHeight(
              child: Row(
                children: [
                  // KIRI: Data Diri (Diri Sendiri)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white70, width: 2),
                          ),
                          child: Center(
                            child: Text(
                              _getInitials(_name),
                              style: TextStyle(
                                color: primaryColor,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _name,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _email,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70, fontSize: 10),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _role,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // GARIS PEMBATAS
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: VerticalDivider(
                      color: Colors.white.withValues(alpha: 0.3),
                      thickness: 1,
                    ),
                  ),

                  // KANAN: Data Partner (Yang Terhubung)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white70, width: 2),
                          ),
                          child: Center(
                            child: Text(
                              _getInitials(_partnerName),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _partnerName,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _partnerEmail,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70, fontSize: 10),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _partnerRole,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          // === JIKA BELUM TERHUBUNG (SOLO) ===
          : Column(
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white70, width: 3),
                  ),
                  child: Center(
                    child: Text(
                      _getInitials(_name),
                      style: TextStyle(
                        color: primaryColor,
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 13),
                Text(
                  _name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _email,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _role,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  String _getInitials(String name) {
    if (name.trim().isEmpty || name == 'Memuat...') return '?';
    final parts = name.trim().split(' ');
    if (parts.length < 2) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  // ===================================================
  // KOMPONEN UI DASAR
  // ===================================================
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildMenuCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        child: Row(
          children: [
            _buildIconContainer(icon),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey[400], size: 21),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
      child: Row(
        children: [
          _buildIconContainer(icon),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: Colors.white,
            activeTrackColor: primaryColor,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildIconContainer(IconData icon) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5F2),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: primaryColor, size: 21),
    );
  }

  // ===================================================
  // MODAL DATA PRIBADI & EDIT
  // ===================================================
  void _showPersonalInfo() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (modalContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 22, right: 22, top: 22, 
            bottom: MediaQuery.of(modalContext).viewInsets.bottom + 22 
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Data Pribadi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),

              _buildInfoRow('Nama Lengkap', _name),
              _buildInfoRow('Email', _email),
              _buildInfoRow('Tipe Akun', _role),
              _buildInfoRow('Nomor Telepon', _phone),
              _buildInfoRow('Tanggal Lahir', _birthDate),
              _buildInfoRow('Jenis Kelamin', _gender),
              _buildInfoRow('Tanggal Bergabung', _joinedDate),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(modalContext),
                      child: const Text('Tutup'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(modalContext); 
                        _showEditProfile(); 
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Edit Profil'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 11)),
          const SizedBox(height: 5),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // ===================================================
  // MODAL EDIT PROFIL
  // ===================================================
  void _showEditProfile() {
    final phoneController = TextEditingController(text: _phone == '-' ? '' : _phone);
    DateTime? selectedBirthDate = _rawBirthDate; 
    String selectedGender = _gender != '-' ? _gender : 'Laki-laki';
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 22, right: 22, top: 22, 
                bottom: MediaQuery.of(context).viewInsets.bottom + 22
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Edit Data Pribadi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),

                  // Input Nomor Telepon
                  const Text('Nomor Telepon', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: 'Contoh: 081234567890',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Input Tanggal Lahir
                  const Text('Tanggal Lahir', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedBirthDate ?? DateTime(2000),
                        firstDate: DateTime(1900),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setModalState(() => selectedBirthDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            selectedBirthDate == null 
                                ? 'Pilih Tanggal' 
                                : '${selectedBirthDate!.day}/${selectedBirthDate!.month}/${selectedBirthDate!.year}',
                            style: TextStyle(color: selectedBirthDate == null ? Colors.grey : Colors.black),
                          ),
                          const Icon(Icons.calendar_today, size: 18),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Input Gender
                  const Text('Jenis Kelamin', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: selectedGender,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Laki-laki', child: Text('Laki-laki')),
                      DropdownMenuItem(value: 'Perempuan', child: Text('Perempuan')),
                    ],
                    onChanged: (val) {
                      if (val != null) setModalState(() => selectedGender = val);
                    },
                  ),
                  const SizedBox(height: 24),

                  // Tombol Simpan
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: isSaving ? null : () async {
                        setModalState(() => isSaving = true);

                        try {
                          final user = _supabase.auth.currentUser;
                          if (user != null) {
                            await _supabase.from('profiles').update({
                              'phone': phoneController.text.trim().isEmpty ? null : phoneController.text.trim(),
                              'gender': selectedGender,
                              'birth_date': selectedBirthDate?.toIso8601String().split('T').first,
                            }).eq('id', user.id);

                            await _fetchProfileData(); // Refresh data UI
                            
                            if (modalContext.mounted) {
                              Navigator.pop(modalContext); // Tutup modal
                              
                              // Tampilkan notifikasi sukses di halaman utama
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Profil berhasil diperbarui!'), 
                                    backgroundColor: Color(0xFF1E9E8E),
                                  ),
                                );
                              }
                            }
                          }
                        } catch (e) {
                          if (modalContext.mounted) {
                            ScaffoldMessenger.of(modalContext).showSnackBar(
                              SnackBar(content: Text('Gagal update: $e'), backgroundColor: Colors.red),
                            );
                          }
                        } finally {
                          if (modalContext.mounted) setModalState(() => isSaving = false);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E9E8E),
                        foregroundColor: Colors.white, 
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: isSaving 
                        ? const SizedBox(
                            width: 20, 
                            height: 20, 
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                          )
                        : const Text(
                            'Simpan Perubahan', 
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.white, 
                            ),
                          ),
                    ),
                  ),
                ],
              ),
            );
          }
        );
      },
    );
  }

  // ===================================================
  // DIALOG LAINNYA
  // ===================================================
  void _showAppSettings() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Pengaturan Aplikasi'),
          content: const Text(
            'Pengaturan tambahan seperti tema, bahasa, '
            'dan preferensi tampilan akan tersedia pada '
            'pengembangan berikutnya.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Mengerti'),
            ),
          ],
        );
      },
    );
  }

  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'MediTrack',
      applicationVersion: '1.0.0',
      applicationLegalese: 'Aplikasi Pengingat dan Pemantauan Konsumsi Obat.',
    );
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature akan dikembangkan pada tahap berikutnya.'),
        backgroundColor: primaryColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ===================================================
  // LOGOUT
  // ===================================================
  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: _confirmLogout,
        icon: const Icon(Icons.logout, size: 19),
        label: const Text(
          'Keluar',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red,
          side: const BorderSide(color: Color(0xFFFFCDD2)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        ),
      ),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Keluar dari MediTrack?'),
          content: const Text('Apakah Anda yakin ingin keluar dari aplikasi?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await _supabase.auth.signOut();
                if (mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const AuthPage()),
                    (route) => false,
                  );
                }
              },
              child: const Text('Keluar', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }
}