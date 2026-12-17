import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'user_role.dart';
import 'signup.dart';
import 'main.dart';
import 'app_data.dart';

/// Halaman masuk untuk peran yang dipilih di halaman awal.
class SignInPage extends StatefulWidget {
  /// Peran yang dipilih; dicocokkan dengan peran akun saat login.
  final UserRole userRole;

  const SignInPage({super.key, required this.userRole});

  /// Mengembalikan state halaman masuk.
  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  static const double _maxContentWidth = 440;

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;

  /// Melepas controller input.
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Memvalidasi form, login ke Supabase, mencocokkan peran, memuat data,
  /// lalu membuka [MainNavigationScreen]. Kegagalan ditampilkan via snackbar.
  Future<void> _handleSignIn() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Login ke Supabase Auth
      final AuthResponse res = await Supabase.instance.client.auth
          .signInWithPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );

      if (res.user != null) {
        // 2. Ambil data profil (role) dari tabel profiles
        final profile = await Supabase.instance.client
            .from('profiles')
            .select('role')
            .eq('id', res.user!.id)
            .single();

        // 3. Validasi apakah role di DB cocok dengan pilihan di UI
        if (profile['role'] != widget.userRole.value) {
          await Supabase.instance.client.auth.signOut(); // Logout paksa

          _showError(
            'Akun Anda terdaftar sebagai ${profile['role']}. Silakan pilih peran yang benar.',
          );
          return;
        }

        // 4. Refresh Data AppData sesuai user yang baru login
        await AppData.instance.fetchAllData();

        // 5. Jika cocok dan data siap, masuk ke aplikasi
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (context) => const MainNavigationScreen(),
            ),
            (route) => false,
          );
        }
      }
    } on AuthException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Terjadi kesalahan: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Menampilkan [message] sebagai snackbar error bila halaman masih aktif.
  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.danger),
    );
  }

  /// Membangun halaman: judul, form, tombol masuk, dan tautan daftar.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxContentWidth),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 32),
                    _buildTextField(
                      controller: _emailController,
                      label: 'Email',
                      hint: 'Masukkan email Anda',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _passwordController,
                      label: 'Password',
                      hint: 'Masukkan password Anda',
                      icon: Icons.lock_outline,
                      isPassword: true,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {},
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                        ),
                        child: const Text('Lupa Password?'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildSubmitButton(),
                    const SizedBox(height: 16),
                    _buildSignUpPrompt(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Mengembalikan penanda peran, judul, dan keterangan sesuai peran.
  Widget _buildHeader() {
    final isRecipient = widget.userRole == UserRole.careRecipient;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isRecipient
                    ? Icons.personal_injury_outlined
                    : Icons.health_and_safety_outlined,
                size: 18,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  widget.userRole.displayName,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Selamat Datang Kembali',
          style: TextStyle(
            fontSize: 24,
            height: 1.3,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isRecipient
              ? 'Masuk untuk melanjutkan pemantauan obat Anda'
              : 'Masuk untuk memantau jadwal obat pasien Anda',
          style: const TextStyle(
            fontSize: 14,
            height: 1.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  /// Mengembalikan tombol "Masuk"; nonaktif dan berputar saat memproses.
  Widget _buildSubmitButton() {
    return FilledButton(
      onPressed: _isLoading ? null : _handleSignIn,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.primaryDark,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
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
          : const Text(
              'Masuk',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
    );
  }

  /// Mengembalikan ajakan daftar yang membuka [SignUpPage] dengan peran sama.
  Widget _buildSignUpPrompt() {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'Belum punya akun?',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        TextButton(
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => SignUpPage(userRole: widget.userRole),
              ),
            );
          },
          style: TextButton.styleFrom(foregroundColor: AppColors.primaryDark),
          child: const Text('Daftar Sekarang'),
        ),
      ],
    );
  }

  /// Mengembalikan input berlabel dengan validasi wajib isi.
  ///
  /// [controller] menyimpan nilai, [label] judul input (label 'Email' juga
  /// memicu cek format), [hint] teks bantuan, [icon] ikon awal,
  /// [isPassword] menyembunyikan teks, [keyboardType] jenis keyboard.
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    /// Membuat border input dengan [color] dan ketebalan [width].
    OutlineInputBorder outline(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: isPassword,
          keyboardType: keyboardType,
          textInputAction: isPassword
              ? TextInputAction.done
              : TextInputAction.next,
          style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 14,
            ),
            prefixIcon: Icon(icon, color: AppColors.textSecondary, size: 20),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
            enabledBorder: outline(AppColors.border),
            focusedBorder: outline(AppColors.primary, 1.5),
            errorBorder: outline(AppColors.danger),
            focusedErrorBorder: outline(AppColors.danger, 1.5),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return '$label tidak boleh kosong';
            }
            if (label == 'Email' && !value.contains('@')) {
              return 'Format email tidak valid';
            }
            return null;
          },
        ),
      ],
    );
  }
}
