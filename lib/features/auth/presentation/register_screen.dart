import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/labeled_field.dart';
import '../application/auth_controller.dart';
import 'widgets/auth_layout.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _submitting = false;
  bool _success = false;
  String? _error;
  Timer? _redirectTimer;

  @override
  void dispose() {
    _redirectTimer?.cancel();
    _fullNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    TextInput.finishAutofillContext();
    setState(() {
      _submitting = true;
      _error = null;
    });

    final error = await ref.read(authControllerProvider.notifier).register(
          fullName: _fullNameController.text,
          username: _usernameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          passwordConfirmation: _confirmController.text,
        );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _submitting = false;
        _error = error;
      });
      return;
    }

    setState(() {
      _submitting = false;
      _success = true;
    });

    _redirectTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) context.go('/login');
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      backLocation: '/login',
      backLabel: 'Masuk',
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: _success ? _successView() : _formView(),
      ),
    );
  }

  Widget _formView() {
    return AutofillGroup(
      key: const ValueKey('register-form'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Buat akun TemanUT',
            style: TextStyle(
              fontSize: 24,
              height: 1.2,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.9,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Satu akun untuk diskusi, materi, dan agenda belajarmu.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.6,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 22),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabeledField(
                  label: 'Nama lengkap',
                  controller: _fullNameController,
                  hint: 'Nama sesuai identitasmu',
                  prefixIcon: Icons.badge_outlined,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: Validators.fullName,
                ),
                const SizedBox(height: 13),
                LabeledField(
                  label: 'Username',
                  controller: _usernameController,
                  hint: 'mis. erickalaziz',
                  prefixIcon: Icons.alternate_email_rounded,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newUsername],
                  autocorrect: false,
                  helperText: 'Huruf, angka, titik, atau garis bawah.',
                  validator: Validators.username,
                ),
                const SizedBox(height: 13),
                LabeledField(
                  label: 'Email',
                  controller: _emailController,
                  hint: 'nama@email.com',
                  prefixIcon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  validator: Validators.email,
                ),
                const SizedBox(height: 13),
                LabeledField(
                  label: 'Password',
                  controller: _passwordController,
                  hint: 'Minimal 8 karakter',
                  prefixIcon: Icons.lock_outline_rounded,
                  obscureText: true,
                  showObscureToggle: true,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  autocorrect: false,
                  validator: (value) =>
                      Validators.password(value, enforceLength: true),
                ),
                const SizedBox(height: 13),
                LabeledField(
                  label: 'Konfirmasi password',
                  controller: _confirmController,
                  hint: 'Ulangi password',
                  prefixIcon: Icons.lock_outline_rounded,
                  obscureText: true,
                  showObscureToggle: true,
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  validator: (value) => Validators.confirmPassword(
                    value,
                    _passwordController.text,
                  ),
                  onSubmitted: (_) => _submit(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  AuthErrorBanner(message: _error!),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 17,
                                height: 17,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text('Mendaftarkan akun...'),
                            ],
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Daftar'),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward_rounded, size: 17),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Dengan mendaftar, kamu menyetujui aturan komunitas TemanUT.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.6,
                    color: AppColors.mutedLight,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Sudah punya akun?',
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
              const SizedBox(width: 5),
              TextButton(
                onPressed: () => context.go('/login'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('Masuk'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _successView() {
    return Column(
      key: const ValueKey('register-success'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.successSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.check_circle_outline_rounded,
              size: 26,
              color: AppColors.success,
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Akun berhasil dibuat',
          style: TextStyle(
            fontSize: 22,
            height: 1.25,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          'Selamat bergabung, ${_fullNameController.text.trim()}! '
          'Silakan masuk dengan akun barumu untuk mulai menjelajah Beranda.',
          style: const TextStyle(
            fontSize: 12.5,
            height: 1.7,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 22),
        SizedBox(
          height: 48,
          child: FilledButton(
            onPressed: () => context.go('/login'),
            child: const Text('Masuk sekarang'),
          ),
        ),
      ],
    );
  }
}
