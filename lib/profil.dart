import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'widget.dart';
import 'auth.dart';
import 'link.dart';
import 'main.dart' show AppColors, AppRadius;

// =====================================================
// HALAMAN PROFIL
// =====================================================

/// Halaman Profil: banner pengguna (dan partner bila terhubung), menu akun,
/// pengaturan, bantuan, serta tombol keluar.
class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  static const double _maxContentWidth = 640;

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

  /// Mengambil profil pengguna dan relasi `active` (partner) dari Supabase,
  /// lalu memperbarui state tampilan.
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
        pRole = partnerData['role'] == 'caregiver'
            ? 'Caregiver'
            : 'Care Recipient';
      }

      if (mounted) {
        setState(() {
          _name = data['name'] ?? 'Pengguna';
          _email = user.email ?? '-';
          _phone = data['phone'] ?? '-';

          if (data['birth_date'] != null) {
            _rawBirthDate = DateTime.parse(data['birth_date']);
            _birthDate =
                '${_rawBirthDate!.day} ${_monthName(_rawBirthDate!.month)} ${_rawBirthDate!.year}';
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
            _joinedDate =
                '${joined.day} ${_monthName(joined.month)} ${joined.year}';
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

  /// Nama bulan lengkap dari [month] (1 = Januari).
  String _monthName(int month) {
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
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        appBar: CustomPageTitle(title: 'Profil', showBackButton: false),
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomPageTitle(title: 'Profil', showBackButton: false),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProfileCard(),
                  const SizedBox(height: 28),

                  const _SectionLabel('Informasi akun'),
                  const SizedBox(height: 12),
                  _MenuCard(
                    children: [
                      _MenuItem(
                        icon: Icons.person_outline_rounded,
                        title: 'Data Pribadi',
                        subtitle: 'Informasi identitas pengguna',
                        onTap: _showPersonalInfo,
                      ),
                      _MenuItem(
                        icon: Icons.link_rounded,
                        title: 'Hubungkan Akun',
                        subtitle: 'Cari dan hubungkan dengan pengguna lain',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => LinkPage(
                                currentUserRole:
                                    _role.toLowerCase() == 'caregiver'
                                    ? 'caregiver'
                                    : 'care_recipient',
                              ),
                            ),
                          ).then((_) {
                            _fetchProfileData(); // Refresh jika habis dari LinkPage
                          });
                        },
                      ),
                      _MenuItem(
                        icon: Icons.history_rounded,
                        title: 'Riwayat Aktivitas',
                        subtitle: 'Aktivitas penggunaan aplikasi',
                        onTap: () => _showComingSoon('Riwayat Aktivitas'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  const _SectionLabel('Pengaturan'),
                  const SizedBox(height: 12),
                  _MenuCard(
                    children: [
                      _SwitchItem(
                        icon: Icons.medication_outlined,
                        title: 'Pengingat Obat',
                        subtitle: 'Pengingat jadwal konsumsi obat',
                        value: _medicineReminder,
                        onChanged: (value) {
                          setState(() => _medicineReminder = value);
                        },
                      ),
                      _SwitchItem(
                        icon: Icons.notifications_outlined,
                        title: 'Notifikasi',
                        subtitle: 'Aktifkan pemberitahuan aplikasi',
                        value: _notificationEnabled,
                        onChanged: (value) {
                          setState(() => _notificationEnabled = value);
                        },
                      ),
                      _MenuItem(
                        icon: Icons.settings_outlined,
                        title: 'Pengaturan Aplikasi',
                        subtitle: 'Preferensi aplikasi MediTrack',
                        onTap: _showAppSettings,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  const _SectionLabel('Bantuan dan informasi'),
                  const SizedBox(height: 12),
                  _MenuCard(
                    children: [
                      _MenuItem(
                        icon: Icons.help_outline_rounded,
                        title: 'Pusat Bantuan',
                        subtitle: 'Panduan penggunaan MediTrack',
                        onTap: () => _showComingSoon('Pusat Bantuan'),
                      ),
                      _MenuItem(
                        icon: Icons.info_outline_rounded,
                        title: 'Tentang MediTrack',
                        subtitle: 'Informasi mengenai aplikasi',
                        onTap: _showAboutDialog,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  _buildLogoutButton(),
                  const SizedBox(height: 24),

                  const Center(
                    child: Column(
                      children: [
                        Text(
                          'MediTrack',
                          style: TextStyle(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Versi 1.0.0',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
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
  // KARTU PROFIL PENGGUNA (BANNER)
  // ===================================================

  /// Banner profil. Bila akun terhubung dengan partner, banner dibagi dua
  /// (pengguna dan partner); jika tidak, hanya menampilkan pengguna.
  Widget _buildProfileCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(AppRadius.card + 4),
      ),
      child: _isLinked
          // === JIKA TERHUBUNG (DIBAGI 2) ===
          ? IntrinsicHeight(
              child: Row(
                children: [
                  // KIRI: Data Diri (Diri Sendiri)
                  Expanded(
                    child: _PersonBlock(
                      initials: _getInitials(_name),
                      name: _name,
                      email: _email,
                      role: _role,
                      compact: true,
                      solidAvatar: true,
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
                    child: _PersonBlock(
                      initials: _getInitials(_partnerName),
                      name: _partnerName,
                      email: _partnerEmail,
                      role: _partnerRole,
                      compact: true,
                      solidAvatar: false,
                    ),
                  ),
                ],
              ),
            )
          // === JIKA BELUM TERHUBUNG (SOLO) ===
          : _PersonBlock(
              initials: _getInitials(_name),
              name: _name,
              email: _email,
              role: _role,
              compact: false,
              solidAvatar: true,
            ),
    );
  }

  /// Mengambil inisial dari [name] (maks. 2 huruf); `?` bila kosong/memuat.
  String _getInitials(String name) {
    if (name.trim().isEmpty || name == 'Memuat...') return '?';
    final parts = name.trim().split(' ');
    if (parts.length < 2) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  // ===================================================
  // MODAL DATA PRIBADI & EDIT
  // ===================================================

  /// Menampilkan bottom sheet data pribadi dengan tombol Tutup dan Edit Profil.
  void _showPersonalInfo() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              22,
              4,
              22,
              MediaQuery.of(modalContext).viewInsets.bottom + 22,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Data Pribadi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 20),

                _InfoRow(label: 'Nama Lengkap', value: _name),
                _InfoRow(label: 'Email', value: _email),
                _InfoRow(label: 'Tipe Akun', value: _role),
                _InfoRow(label: 'Nomor Telepon', value: _phone),
                _InfoRow(label: 'Tanggal Lahir', value: _birthDate),
                _InfoRow(label: 'Jenis Kelamin', value: _gender),
                _InfoRow(label: 'Tanggal Bergabung', value: _joinedDate),

                const SizedBox(height: 8),

                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(modalContext),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryDark,
                            side: const BorderSide(color: AppColors.primary),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.control,
                              ),
                            ),
                          ),
                          child: const Text('Tutup'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: FilledButton(
                          onPressed: () {
                            Navigator.pop(modalContext);
                            _showEditProfile();
                          },
                          style: _filledButtonStyle(),
                          child: const Text('Edit Profil'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ===================================================
  // MODAL EDIT PROFIL
  // ===================================================

  /// Menampilkan bottom sheet edit (telepon, tanggal lahir, jenis kelamin)
  /// dan menyimpannya ke tabel `profiles`, lalu memuat ulang data profil.
  void _showEditProfile() {
    final phoneController = TextEditingController(
      text: _phone == '-' ? '' : _phone,
    );
    DateTime? selectedBirthDate = _rawBirthDate;
    String selectedGender = _gender != '-' ? _gender : 'Laki-laki';
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  22,
                  4,
                  22,
                  MediaQuery.of(context).viewInsets.bottom + 22,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Edit Data Pribadi',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Input Nomor Telepon
                    const _FieldLabel('Nomor Telepon'),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                      decoration: _buildInputDecoration(
                        hint: 'Contoh: 081234567890',
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Input Tanggal Lahir
                    const _FieldLabel('Tanggal Lahir'),
                    InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedBirthDate ?? DateTime(2000),
                          firstDate: DateTime(1900),
                          lastDate: DateTime.now(),
                          builder: _pickerThemeBuilder,
                        );
                        if (picked != null) {
                          setModalState(() => selectedBirthDate = picked);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 15,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(
                            AppRadius.control,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              selectedBirthDate == null
                                  ? 'Pilih Tanggal'
                                  : '${selectedBirthDate!.day}/${selectedBirthDate!.month}/${selectedBirthDate!.year}',
                              style: TextStyle(
                                fontSize: 14,
                                color: selectedBirthDate == null
                                    ? AppColors.textMuted
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                              color: AppColors.primaryDark,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Input Gender
                    const _FieldLabel('Jenis Kelamin'),
                    DropdownButtonFormField<String>(
                      initialValue: selectedGender,
                      decoration: _buildInputDecoration(),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                        fontFamily: 'Poppins',
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      items: const [
                        DropdownMenuItem(
                          value: 'Laki-laki',
                          child: Text('Laki-laki'),
                        ),
                        DropdownMenuItem(
                          value: 'Perempuan',
                          child: Text('Perempuan'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedGender = val);
                        }
                      },
                    ),
                    const SizedBox(height: 24),

                    // Tombol Simpan
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                setModalState(() => isSaving = true);

                                try {
                                  final user = _supabase.auth.currentUser;
                                  if (user != null) {
                                    await _supabase
                                        .from('profiles')
                                        .update({
                                          'phone':
                                              phoneController.text
                                                  .trim()
                                                  .isEmpty
                                              ? null
                                              : phoneController.text.trim(),
                                          'gender': selectedGender,
                                          'birth_date': selectedBirthDate
                                              ?.toIso8601String()
                                              .split('T')
                                              .first,
                                        })
                                        .eq('id', user.id);

                                    await _fetchProfileData(); // Refresh data UI

                                    if (modalContext.mounted) {
                                      Navigator.pop(
                                        modalContext,
                                      ); // Tutup modal

                                      // Tampilkan notifikasi sukses di halaman utama
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Profil berhasil diperbarui!',
                                            ),
                                            backgroundColor:
                                                AppColors.primaryDark,
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      }
                                    }
                                  }
                                } catch (e) {
                                  if (modalContext.mounted) {
                                    ScaffoldMessenger.of(modalContext)
                                        .showSnackBar(
                                          SnackBar(
                                            content: Text('Gagal update: $e'),
                                            backgroundColor: AppColors.danger,
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                  }
                                } finally {
                                  if (modalContext.mounted) {
                                    setModalState(() => isSaving = false);
                                  }
                                }
                              },
                        style: _filledButtonStyle(),
                        child: isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Simpan Perubahan',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ===================================================
  // DIALOG LAINNYA
  // ===================================================

  /// Dialog informasi bahwa pengaturan aplikasi belum tersedia.
  void _showAppSettings() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card + 4),
          ),
          title: const Text(
            'Pengaturan Aplikasi',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          content: const Text(
            'Pengaturan tambahan seperti tema, bahasa, '
            'dan preferensi tampilan akan tersedia pada '
            'pengembangan berikutnya.',
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
              ),
              child: const Text('Mengerti'),
            ),
          ],
        );
      },
    );
  }

  /// Menampilkan dialog "Tentang" bawaan Flutter berisi info aplikasi.
  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'MediTrack',
      applicationVersion: '1.0.0',
      applicationLegalese: 'Aplikasi Pengingat dan Pemantauan Konsumsi Obat.',
    );
  }

  /// Snackbar untuk fitur yang belum tersedia. [feature] nama fitur.
  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature akan dikembangkan pada tahap berikutnya.'),
        backgroundColor: AppColors.primaryDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ===================================================
  // LOGOUT
  // ===================================================

  /// Tombol keluar bergaya outline merah lembut.
  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: _confirmLogout,
        icon: const Icon(Icons.logout_rounded, size: 20),
        label: const Text(
          'Keluar',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.danger,
          side: BorderSide(color: AppColors.danger.withValues(alpha: 0.35)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
        ),
      ),
    );
  }

  /// Dialog konfirmasi keluar; bila disetujui, sign out lalu kembali ke
  /// [AuthPage].
  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card + 4),
          ),
          title: const Text(
            'Keluar dari MediTrack?',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          content: const Text(
            'Apakah Anda yakin ingin keluar dari aplikasi?',
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
              ),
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
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              child: const Text(
                'Keluar',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );
  }
}

// =====================================================
// STYLE DAN HELPER BERSAMA
// =====================================================

/// Dekorasi input seragam untuk field pada sheet edit. [hint] opsional.
InputDecoration _buildInputDecoration({String? hint}) {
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

/// Membungkus date picker agar memakai warna utama aplikasi.
Widget _pickerThemeBuilder(BuildContext context, Widget? child) {
  return Theme(
    data: Theme.of(context).copyWith(
      colorScheme: const ColorScheme.light(primary: AppColors.primaryDark),
    ),
    child: child!,
  );
}

// =====================================================
// KOMPONEN REUSABLE
// =====================================================

/// Judul seksi pada halaman profil.
class _SectionLabel extends StatelessWidget {
  final String title;

  const _SectionLabel(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }
}

/// Label di atas field pada sheet edit.
class _FieldLabel extends StatelessWidget {
  final String label;

  const _FieldLabel(this.label);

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

/// Satu baris label-nilai pada sheet Data Pribadi.
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kotak ikon menu (latar [AppColors.primarySoft], ikon primaryDark).
class _MenuIcon extends StatelessWidget {
  final IconData icon;

  const _MenuIcon(this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Icon(icon, color: AppColors.primaryDark, size: 21),
    );
  }
}

/// Kartu berisi daftar menu; antar item diberi garis pemisah tipis.
class _MenuCard extends StatelessWidget {
  final List<Widget> children;

  const _MenuCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(
                color: AppColors.border,
                height: 1,
                indent: 69,
                endIndent: 0,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Item menu yang dapat diketuk: ikon, judul, subjudul, dan tanda panah.
class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            _MenuIcon(icon),
            const SizedBox(width: 13),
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
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

/// Item pengaturan dengan saklar. [value] status saat ini dan [onChanged]
/// dipanggil saat saklar diubah.
class _SwitchItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Row(
        children: [
          _MenuIcon(icon),
          const SizedBox(width: 13),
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
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.primaryDark,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// Blok identitas pada banner profil: avatar inisial, nama, email, dan peran.
///
/// [compact] true untuk tampilan setengah lebar (mode terhubung).
/// [solidAvatar] true memberi avatar putih penuh, false avatar transparan.
class _PersonBlock extends StatelessWidget {
  final String initials;
  final String name;
  final String email;
  final String role;
  final bool compact;
  final bool solidAvatar;

  const _PersonBlock({
    required this.initials,
    required this.name,
    required this.email,
    required this.role,
    required this.compact,
    required this.solidAvatar,
  });

  @override
  Widget build(BuildContext context) {
    final avatarSize = compact ? 60.0 : 76.0;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: avatarSize,
          height: avatarSize,
          decoration: BoxDecoration(
            color: solidAvatar
                ? Colors.white
                : Colors.white.withValues(alpha: 0.2),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.7),
              width: compact ? 2 : 3,
            ),
          ),
          child: Center(
            child: Text(
              initials,
              style: TextStyle(
                color: solidAvatar ? AppColors.primaryDark : Colors.white,
                fontSize: compact ? 20 : 25,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        SizedBox(height: compact ? 10 : 14),
        Text(
          name,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white,
            fontSize: compact ? 14 : 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          email,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
        SizedBox(height: compact ? 8 : 12),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 12,
            vertical: compact ? 4 : 6,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            role,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
