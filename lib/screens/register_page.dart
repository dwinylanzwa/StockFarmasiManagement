import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../errors/auth_exception.dart';
import '../navigation/route_paths.dart';
import '../providers/auth_provider.dart';
import '../utils/validators.dart';
import '../widgets/password_field.dart';
import '../theme/app_theme.dart';

/// Registrasi mandiri. SENGAJA tidak ada pilihan role: semua akun yang
/// dibuat di sini berstatus Pengguna.
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authProvider.notifier).register(
            nama: _namaController.text,
            email: _emailController.text,
            password: _passwordController.text,
          );
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registrasi berhasil. Silakan login.'),
        ),
      );
      context.go(RoutePaths.login);
    } on AuthException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (e, st) {
      debugPrint('[Register] error: $e\n$st');
      if (mounted) {
        setState(() => _errorMessage = 'Terjadi kesalahan tak terduga.');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _label(String teks) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(teks,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold)),
      );

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.light;
    const gelap = Color(0xFF2C3B59);

    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: AppTheme.biruMuda,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(36),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Daftar',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 33,
                              fontWeight: FontWeight.bold)),
                      const Text(
                        'Dengan mendaftar, Anda menyetujui Ketentuan Penggunaan.',
                        style: TextStyle(color: gelap, fontSize: 11),
                      ),
                      const SizedBox(height: 32),
                      if (_errorMessage != null) ...[
                        _MessageBox(
                          message: _errorMessage!,
                          color: theme.colorScheme.errorContainer,
                          onColor: theme.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(height: 16),
                      ],
                      _label('Nama Lengkap'),
                      TextFormField(
                        controller: _namaController,
                        enabled: !_isSubmitting,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        validator: Validators.nama,
                        decoration: const InputDecoration(hintText: 'Nama Lengkap'),
                      ),
                      const SizedBox(height: 16),
                      _label('Surel'),
                      TextFormField(
                        controller: _emailController,
                        enabled: !_isSubmitting,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        validator: Validators.email,
                        decoration: const InputDecoration(hintText: 'Surel'),
                      ),
                      const SizedBox(height: 16),
                      _label('Kata Sandi'),
                      PasswordField(
                        controller: _passwordController,
                        label: 'Kata Sandi',
                        hint: 'Kata Sandi',
                        enabled: !_isSubmitting,
                        validator: Validators.newPassword,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                      ),
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          'Minimal 8 karakter, mengandung huruf dan angka.',
                          style: TextStyle(color: Colors.white, fontSize: 11),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _label('Konfirmasi Kata Sandi'),
                      PasswordField(
                        controller: _confirmController,
                        label: 'Konfirmasi Kata Sandi',
                        hint: 'Konfirmasi Kata Sandi',
                        enabled: !_isSubmitting,
                        validator: Validators.confirmPassword(
                          () => _passwordController.text,
                        ),
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.newPassword],
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _isSubmitting ? null : _submit,
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Daftar'),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Row(children: [
                          Expanded(child: Divider(color: Colors.white54)),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text('atau',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 11)),
                          ),
                          Expanded(child: Divider(color: Colors.white54)),
                        ]),
                      ),
                      TextButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => context.go(RoutePaths.login),
                        style: TextButton.styleFrom(foregroundColor: gelap),
                        child: const Text('Sudah punya akun? Masuk disini.',
                            style: TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageBox extends StatelessWidget {
  const _MessageBox({
    required this.message,
    required this.color,
    required this.onColor,
  });

  final String message;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(message, style: TextStyle(color: onColor)),
    );
  }
}