import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const Color primaryColor = Color(0xFF1E9E8E);

class LinkPage extends StatefulWidget {
  final String currentUserRole; // 'caregiver' atau 'care_recipient'

  const LinkPage({super.key, required this.currentUserRole});

  @override
  State<LinkPage> createState() => _LinkPageState();
}

class _LinkPageState extends State<LinkPage> {
  final _supabase = Supabase.instance.client;
  
  bool _isLoading = true;
  List<Map<String, dynamic>> _pendingRequests = [];
  List<Map<String, dynamic>> _searchResults = [];
  
  // State untuk pencarian
  bool _isSearching = false;
  bool _hasSearched = false;
  final TextEditingController _searchController = TextEditingController();

  // Cek apakah user sekarang Caregiver atau Recipient
  bool get _isCaregiver => widget.currentUserRole == 'caregiver';
  
  // Kebalikan role untuk mencari
  String get _targetRole => _isCaregiver ? 'care_recipient' : 'caregiver';

  @override
  void initState() {
    super.initState();
    _fetchPendingRequests();
  }

  // 1. Ambil data permintaan yang masuk (status: pending)
  Future<void> _fetchPendingRequests() async {
    final userId = _supabase.auth.currentUser!.id;
    try {
      // Tarik data relasi dulu
      final data = await _supabase
          .from('care_relationships')
          .select()
          .eq(_isCaregiver ? 'caregiver_id' : 'care_recipient_id', userId)
          .eq('status', 'pending');

      List<Map<String, dynamic>> requestsWithProfile = [];

      // Looping buat narik profil user yang ngirim request
      for (var req in data) {
        final targetId = _isCaregiver ? req['care_recipient_id'] : req['caregiver_id'];
        
        final profile = await _supabase
            .from('profiles')
            .select('name, phone')
            .eq('id', targetId)
            .single();

        requestsWithProfile.add({
          ...req,
          'profile_data': profile, // Simpan data profil di sini
        });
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

  // 2. Fungsi untuk menyensor Teks
  String _sensorName(String name) {
    if (name.isEmpty) return '***';
    if (name.length <= 2) return '${name[0]}***${name[name.length - 1]}';
    return '${name[0]}***${name[name.length - 1]}';
  }

  String _sensorPhone(String phone) {
    if (phone.isEmpty || phone == '-') return '******';
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 7) return '********';
    final start = digits.substring(0, 4);
    final end = digits.substring(digits.length - 2);
    return '$start******$end';
  }

  // 3. Fungsi Cari Pengguna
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

  // 4. Fungsi Kirim Permintaan (Status: Pending)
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permintaan terkirim! Menunggu konfirmasi.'), backgroundColor: primaryColor),
        );
        setState(() {
          _searchResults = [];
          _searchController.clear();
          _hasSearched = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // 5. Fungsi Konfirmasi (Terima Link)
  Future<void> _confirmRequest(int relationshipId) async {
    try {
      await _supabase
          .from('care_relationships')
          .update({'status': 'active'})
          .eq('id', relationshipId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Akun berhasil dihubungkan!'), backgroundColor: primaryColor),
        );
        _fetchPendingRequests(); // Refresh list
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Hubungkan Akun'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // BAGIAN 1: PERMINTAAN MASUK (Yang minta konfirmasi)
                  if (_pendingRequests.isNotEmpty) ...[
                    const Text('Permintaan Menghubungkan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    ..._pendingRequests.map((req) {
                      final profile = req['profile_data'] ?? {}; // <-- Ambil dari data manual join
                      final name = profile['name'] ?? 'Pengguna';
                      final phone = profile['phone'] ?? '-';
                      
                      return Card(
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: primaryColor.withValues(alpha: 0.1),
                            child: const Icon(Icons.person, color: primaryColor),
                          ),
                          title: Text(name),
                          subtitle: Text(phone),
                          trailing: ElevatedButton(
                            onPressed: () => _confirmRequest(req['id']),
                            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
                            child: const Text('Konfirmasi', style: TextStyle(color: Colors.white)),
                          ),
                        ),
                      );
                    }).toList(),
                    const Divider(height: 40),
                  ],

                  // BAGIAN 2: PENCARIAN AKUN
                  Text(_isCaregiver ? 'Cari Care Recipient' : 'Cari Caregiver', 
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 5),
                  Text('Gunakan email untuk mencari. Data yang tampil disensor demi privasi.',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                  const SizedBox(height: 15),

                  // Search Bar
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Ketik email target...',
                            prefixIcon: const Icon(Icons.search),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          onSubmitted: _searchUser,
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isSearching ? null : () => _searchUser(_searchController.text),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _isSearching 
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text('Cari', style: TextStyle(color: Colors.white)),
                        ),
                      )
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Hasil Pencarian
                  if (_hasSearched && _searchResults.isEmpty)
                    const Center(child: Text('Akun tidak ditemukan.', style: TextStyle(color: Colors.grey))),

                  ..._searchResults.map((user) {
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        side: BorderSide(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.grey[200],
                              child: Icon(Icons.person, color: Colors.grey[500]),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // DATA DISENSOR
                                  Text(_sensorName(user['name'] ?? ''), style: const TextStyle(fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Text('Telp: ${_sensorPhone(user['phone'] ?? '')}', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () => _sendRequest(user['id']),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: const Text('Hubungkan'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
    );
  }
}