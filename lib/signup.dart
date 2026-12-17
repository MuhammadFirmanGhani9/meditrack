import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'user_role.dart';
import 'signin.dart';
import 'main.dart' show AppColors, AppRadius;

/// Halaman daftar akun untuk peran yang dipilih di halaman awal.
class SignUpPage extends StatefulWidget {
  /// Peran yang disimpan ke akun baru.
  final UserRole userRole;

  const SignUpPage({super.key, required this.userRole});

  /// Mengembalikan state halaman daftar.
  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  static const double _maxContentWidth = 440;

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;

  /// Melepas controller input.
  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Memvalidasi form, mendaftarkan akun ke Supabase, lalu membuka
  /// [SignInPage]. Kegagalan ditampilkan via snackbar.
  Future<void> _handleSignUp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Proses Sign Up ke Supabase Auth
      // Data 'name' dan 'role' akan ditangkap oleh Trigger handle_new_user() di database Anda
      final response = await Supabase.instance.client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        data: {
          'name': _nameController.text.trim(),
          'role': widget.userRole.value, // 'care_recipient' atau 'caregiver'
        },
      );

      // 2. Cek apakah user berhasil dibuat
      if (response.user != null) {
        // Opsional: memastikan trigger database sudah mengisi tabel profiles
        try {
          await Supabase.instance.client
              .from('profiles')
              .select('id')
              .eq('id', response.user!.id)
              .maybeSingle();
        } catch (e) {
          debugPrint(
            'Peringatan: Profil mungkin belum selesai dibuat oleh trigger. $e',
          );
        }

        if (mounted) {
          _showMessage(
            'Pendaftaran berhasil! Silakan masuk.',
            AppColors.primaryDark,
          );
          _openSignIn();
        }
      }
    } on AuthException catch (e) {
      // Error dari Supabase (misal: email sudah terdaftar, password lemah)
      _showMessage(e.message, AppColors.danger);
    } catch (e) {
      _showMessage('Terjadi kesalahan: $e', AppColors.danger);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Menampilkan snackbar berisi [message] dengan latar [color] bila halaman
  /// masih aktif.
  void _showMessage(String message, Color color) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  /// Mengganti halaman ini dengan [SignInPage] untuk peran yang sama.
  void _openSignIn() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => SignInPage(userRole: widget.userRole),
      ),
    );
  }

  /// Membangun halaman: judul, form, tombol daftar, dan tautan masuk.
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
                      controller: _nameController,
                      label: 'Nama Lengkap',
                      hint: 'Masukkan nama lengkap Anda',
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: 16),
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
                      hint: 'Buat password minimal 6 karakter',
                      icon: Icons.lock_outline,
                      isPassword: true,
                    ),
                    const SizedBox(height: 32),
                    _buildSubmitButton(),
                    const SizedBox(height: 16),
                    _buildSignInPrompt(),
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
                widget.userRole.icon,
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
          'Buat Akun Baru',
          style: TextStyle(
            fontSize: 24,
            height: 1.3,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.userRole == UserRole.careRecipient
              ? 'Daftar untuk mulai memantau jadwal obat Anda'
              : 'Daftar untuk memantau jadwal obat pasien Anda',
          style: const TextStyle(
            fontSize: 14,
            height: 1.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  /// Mengembalikan tombol "Daftar"; nonaktif dan berputar saat memproses.
  Widget _buildSubmitButton() {
    return FilledButton(
      onPressed: _isLoading ? null : _handleSignUp,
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
              'Daftar',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
    );
  }

  /// Mengembalikan ajakan masuk bagi yang sudah punya akun.
  Widget _buildSignInPrompt() {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'Sudah punya akun?',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        TextButton(
          onPressed: _openSignIn,
          style: TextButton.styleFrom(foregroundColor: AppColors.primaryDark),
          child: const Text('Masuk'),
        ),
      ],
    );
  }

  /// Mengembalikan input berlabel dengan validasi.
  ///
  /// [controller] menyimpan nilai, [label] judul input (label 'Email' dan
  /// 'Password' memicu cek tambahan), [hint] teks bantuan, [icon] ikon awal,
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
            if (label == 'Password' && value.length < 6) {
              return 'Password minimal 6 karakter';
            }
            return null;
          },
        ),
      ],
    );
  }
}
