import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show AppColors, AppRadius;

/// Dipertahankan agar referensi dari file lain tetap berfungsi.
const Color primaryColor = AppColors.primary;

/// Halaman untuk menghubungkan akun caregiver dan care recipient.
class LinkPage extends StatefulWidget {
  /// 'caregiver' atau 'care_recipient'.
  final String currentUserRole;

  const LinkPage({super.key, required this.currentUserRole});

  /// Mengembalikan state halaman.
  @override
  State<LinkPage> createState() => _LinkPageState();
}

class _LinkPageState extends State<LinkPage> {
  static const double _maxContentWidth = 640;

  final _supabase = Supabase.instance.client;

  bool _isLoading = true;
  List<Map<String, dynamic>> _pendingRequests = [];
  List<Map<String, dynamic>> _searchResults = [];

  // State untuk pencarian
  bool _isSearching = false;
  bool _hasSearched = false;
  final TextEditingController _searchController = TextEditingController();

  bool get _isCaregiver => widget.currentUserRole == 'caregiver';

  // Kebalikan role untuk mencari
  String get _targetRole => _isCaregiver ? 'care_recipient' : 'caregiver';

  /// Memuat permintaan pending saat halaman dibuka.
  @override
  void initState() {
    super.initState();
    _fetchPendingRequests();
  }

  /// Mengambil relasi berstatus pending beserta profil pihak lainnya.
  Future<void> _fetchPendingRequests() async {
    final userId = _supabase.auth.currentUser!.id;
    try {
      final data = await _supabase
          .from('care_relationships')
          .select()
          .eq(_isCaregiver ? 'caregiver_id' : 'care_recipient_id', userId)
          .eq('status', 'pending');

      List<Map<String, dynamic>> requestsWithProfile = [];

      for (var req in data) {
        final targetId = _isCaregiver
            ? req['care_recipient_id']
            : req['caregiver_id'];

        final profile = await _supabase
            .from('profiles')
            .select('name, phone')
            .eq('id', targetId)
            .single();

        requestsWithProfile.add({...req, 'profile_data': profile});
      }

      if (mounted) {
        setState(() {
          _pendingRequests = requestsWithProfile;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching requests: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Mengembalikan [name] yang disensor (huruf pertama dan terakhir).
  String _sensorName(String name) {
    if (name.isEmpty) return '***';
    if (name.length <= 2) return '${name[0]}***${name[name.length - 1]}';
    return '${name[0]}***${name[name.length - 1]}';
  }

  /// Mengembalikan [phone] yang disensor (4 digit awal dan 2 digit akhir).
  String _sensorPhone(String phone) {
    if (phone.isEmpty || phone == '-') return '******';
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 7) return '********';
    final start = digits.substring(0, 4);
    final end = digits.substring(digits.length - 2);
    return '$start******$end';
  }

  /// Mencari maksimal 5 profil berperan lawan yang email-nya memuat [query].
  Future<void> _searchUser(String query) async {
    if (query.isEmpty) return;
    setState(() {
      _isSearching = true;
      _hasSearched = true;
    });

    try {
      final data = await _supabase
          .from('profiles')
          .select('id, name, phone, email')
          .eq('role', _targetRole)
          .ilike('email', '%$query%')
          .neq('id', _supabase.auth.currentUser!.id)
          .limit(5);

      if (mounted) {
        setState(() {
          _searchResults = List<Map<String, dynamic>>.from(data);
          _isSearching = false;
        });
      }
    } catch (e) {
      debugPrint('Error search: $e');
      if (mounted) setState(() => _isSearching = false);
    }
  }

  /// Mengirim permintaan pending ke pengguna [targetUserId].
  Future<void> _sendRequest(String targetUserId) async {
    final myId = _supabase.auth.currentUser!.id;

    try {
      final caregiverId = _isCaregiver ? myId : targetUserId;
      final careRecipientId = _isCaregiver ? targetUserId : myId;

      await _supabase.from('care_relationships').insert({
        'caregiver_id': caregiverId,
        'care_recipient_id': careRecipientId,
        'status': 'pending',
      });

      if (mounted) {
        _showMessage(
          'Permintaan terkirim! Menunggu konfirmasi.',
          AppColors.primaryDark,
        );
        setState(() {
          _searchResults = [];
          _searchController.clear();
          _hasSearched = false;
        });
      }
    } catch (e) {
      _showMessage('Gagal: $e', AppColors.danger);
    }
  }

  /// Mengaktifkan relasi [relationshipId] lalu memuat ulang daftar.
  Future<void> _confirmRequest(int relationshipId) async {
    try {
      await _supabase
          .from('care_relationships')
          .update({'status': 'active'})
          .eq('id', relationshipId);

      if (mounted) {
        _showMessage('Akun berhasil dihubungkan!', AppColors.primaryDark);
        _fetchPendingRequests();
      }
    } catch (e) {
      _showMessage('Gagal: $e', AppColors.danger);
    }
  }

  /// Menampilkan snackbar [message] berlatar [color] bila halaman masih aktif.
  void _showMessage(String message, Color color) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  /// Membangun halaman: permintaan pending, lalu pencarian akun.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Hubungkan Akun',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: _maxContentWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_pendingRequests.isNotEmpty) ...[
                          _buildSectionTitle('Permintaan Menghubungkan'),
                          const SizedBox(height: 12),
                          ..._pendingRequests.map(_buildPendingCard),
                          const SizedBox(height: 20),
                        ],
                        _buildSectionTitle(
                          _isCaregiver
                              ? 'Cari Care Recipient'
                              : 'Cari Caregiver',
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Gunakan email untuk mencari. Data yang tampil disensor demi privasi.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildSearchBar(),
                        const SizedBox(height: 16),
                        if (_hasSearched &&
                            !_isSearching &&
                            _searchResults.isEmpty)
                          _buildNotFound(),
                        ..._searchResults.map(_buildResultCard),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  /// Mengembalikan judul seksi berisi [title].
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }

  /// Mengembalikan kartu untuk satu permintaan pending [req].
  Widget _buildPendingCard(Map<String, dynamic> req) {
    final profile = req['profile_data'] ?? {};

    return _PersonCard(
      name: profile['name'] ?? 'Pengguna',
      detail: profile['phone'] ?? '-',
      actionLabel: 'Konfirmasi',
      onAction: () => _confirmRequest(req['id']),
    );
  }

  /// Mengembalikan kartu hasil pencarian [user] dengan data disensor.
  Widget _buildResultCard(Map<String, dynamic> user) {
    return _PersonCard(
      name: _sensorName(user['name'] ?? ''),
      detail: 'Telp: ${_sensorPhone(user['phone'] ?? '')}',
      actionLabel: 'Hubungkan',
      onAction: () => _sendRequest(user['id']),
    );
  }

  /// Mengembalikan kolom pencarian email beserta tombol "Cari".
  Widget _buildSearchBar() {
    OutlineInputBorder outline(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Ketik email target...',
              hintStyle: const TextStyle(color: AppColors.textMuted),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.textSecondary,
              ),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
              enabledBorder: outline(AppColors.border),
              focusedBorder: outline(AppColors.primary, 1.5),
            ),
            onSubmitted: _searchUser,
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: _isSearching
              ? null
              : () => _searchUser(_searchController.text),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryDark,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.primaryDark,
            minimumSize: const Size(72, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
          ),
          child: _isSearching
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text('Cari'),
        ),
      ],
    );
  }

  /// Mengembalikan pesan saat pencarian tidak menemukan akun.
  Widget _buildNotFound() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(
            Icons.person_search_rounded,
            size: 32,
            color: AppColors.textMuted,
          ),
          SizedBox(height: 8),
          Text(
            'Akun tidak ditemukan.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Kartu satu pengguna: avatar, nama, detail, dan satu tombol aksi.
class _PersonCard extends StatelessWidget {
  /// Nama yang ditampilkan.
  final String name;

  /// Keterangan di bawah nama.
  final String detail;

  /// Teks tombol aksi.
  final String actionLabel;

  /// Aksi saat tombol ditekan.
  final VoidCallback onAction;

  const _PersonCard({
    required this.name,
    required this.detail,
    required this.actionLabel,
    required this.onAction,
  });

  /// Mengembalikan kartu berbingkai tipis.
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: AppColors.primarySoft,
            child: Icon(Icons.person_rounded, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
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
                  detail,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: onAction,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryDark,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
