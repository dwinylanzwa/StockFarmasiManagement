import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../errors/auth_exception.dart';
import '../models/auth_state.dart';
import '../navigation/route_paths.dart';
import '../providers/auth_provider.dart';
import '../utils/validators.dart';
import '../widgets/password_field.dart';
import '../theme/app_theme.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Menjalankan aksi login dengan penanganan loading dan error yang sama.
  Future<void> _run(Future<void> Function() action) async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await action();
      // Sukses: AuthState menjadi Authenticated dan layar diganti.
    } on SignInCancelledException {
      // Dibatalkan pengguna: tidak perlu menampilkan error.
    } on AuthException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'Terjadi kesalahan tak terduga.');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _submitEmail() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return Future<void>.value();
    }
    return _run(
      () => ref.read(authProvider.notifier).signInWithEmail(
            email: _emailController.text,
            password: _passwordController.text,
          ),
    );
  }

  Future<void> _submitGoogle() {
    return _run(() => ref.read(authProvider.notifier).signInWithGoogle());
  }

  void _openRegister() => context.go(RoutePaths.register);
    void _belumTersedia(String fitur) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$fitur belum tersedia.')));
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
    final authState = ref.watch(authProvider);
    final info = authState is AuthUnauthenticated ? authState.message : null;
    final theme = AppTheme.light;
    const gelap = Color(0xFF2C3B59);

    final tombolSosial = FilledButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: AppTheme.biru,
    );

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
                      const Text('Masuk',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 33,
                              fontWeight: FontWeight.bold)),
                      const Text(
                        'Dengan masuk, Anda menyetujui Ketentuan Penggunaan.',
                        style: TextStyle(color: gelap, fontSize: 11),
                      ),
                      const SizedBox(height: 32),
                      if (info != null && _errorMessage == null) ...[
                        _MessageBox(
                          message: info,
                          color: theme.colorScheme.secondaryContainer,
                          onColor: theme.colorScheme.onSecondaryContainer,
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (_errorMessage != null) ...[
                        _MessageBox(
                          message: _errorMessage!,
                          color: theme.colorScheme.errorContainer,
                          onColor: theme.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(height: 16),
                      ],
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
                        validator: Validators.loginPassword,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        onFieldSubmitted: (_) => _submitEmail(),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => _belumTersedia('Lupa kata sandi'),
                          style: TextButton.styleFrom(foregroundColor: gelap),
                          child: const Text('Lupa kata sandi?',
                              style: TextStyle(fontSize: 11)),
                        ),
                      ),
                      FilledButton(
                        onPressed: _isSubmitting ? null : _submitEmail,
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Masuk'),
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
                      FilledButton.icon(
                        onPressed: _isSubmitting ? null : _submitGoogle,
                        style: tombolSosial,
                        icon: const Icon(Icons.email_outlined,
                            ),
                        label: const Text('Masuk dengan Google'),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: () => _belumTersedia('Login Facebook'),
                        style: tombolSosial,
                        icon: const Icon(Icons.facebook,
                            color: Color(0xFF1877F2)),
                        label: const Text('Masuk dengan Facebook'),
                      ),
                      TextButton(
                        onPressed: _isSubmitting ? null : _openRegister,
                        style: TextButton.styleFrom(foregroundColor: gelap),
                        child: const Text('Belum punya akun? Daftar disini.',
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