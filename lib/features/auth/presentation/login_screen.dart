import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/chunky_button.dart';
import '../logic/auth_controller.dart';
import 'auth_widgets.dart';
import 'register_screen.dart';

/// Masuk — green hero, then a card with email and password against
/// POST /auth/login, and a secondary button to create an account.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, this.controller});

  /// Injectable for tests.
  final AuthController? controller;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => controller ?? AuthController(),
      child: const _LoginBody(),
    );
  }
}

class _LoginBody extends StatefulWidget {
  const _LoginBody();

  @override
  State<_LoginBody> createState() => _LoginBodyState();
}

class _LoginBodyState extends State<_LoginBody> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final c = context.read<AuthController>();
    final step = await c.login(email: _email.text, password: _password.text);
    if (!mounted) return;
    if (step == LoginStep.signedIn) return enterApp(context);
    if (step != LoginStep.chooseRole) return;

    // Two-role account: ask which side of BagiRasa to open.
    final role = await showRolePickerSheet(
      context,
      roles: c.rolesToChoose!,
      title: 'Masuk sebagai',
      subtitle: 'Akunmu punya dua peran. Kamu bisa pindah akun kapan saja dari Profil.',
    );
    if (!mounted) return;
    if (role == null) return c.cancelRoleChoice();
    if (await c.completeLogin(role) && mounted) enterApp(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AuthController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AutofillGroup(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const AuthHero(),
            Transform.translate(
              offset: const Offset(0, -36),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AuthCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Masuk ke akunmu',
                        style: AppTextStyles.sectionTitle,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Lanjutkan berbagi dan menyelamatkan makanan.',
                        style: AppTextStyles.caption.copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 20),
                      AuthTextField(
                        label: 'Email',
                        hint: 'nama@email.com',
                        icon: Icons.mail_outline_rounded,
                        controller: _email,
                        error: c.errorFor('email'),
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        onChanged: (_) => c.clearError('email'),
                      ),
                      const SizedBox(height: 16),
                      AuthTextField(
                        label: 'Kata sandi',
                        hint: 'Kata sandimu',
                        icon: Icons.lock_outline_rounded,
                        controller: _password,
                        error: c.errorFor('password'),
                        obscureText: !_showPassword,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        onChanged: (_) => c.clearError('password'),
                        onSubmitted: (_) => _submit(),
                        trailing: PasswordToggle(
                          visible: _showPassword,
                          onTap: () =>
                              setState(() => _showPassword = !_showPassword),
                        ),
                      ),
                      if (c.serverError != null) ...[
                        const SizedBox(height: 16),
                        AuthErrorBanner(message: c.serverError!),
                      ],
                      const SizedBox(height: 22),
                      ChunkyButton(
                        label: c.isSubmitting ? 'Memproses…' : 'Masuk',
                        height: 54,
                        borderRadius: AppRadius.r14,
                        onTap: c.isSubmitting ? null : _submit,
                      ),
                      const SizedBox(height: 18),
                      const AuthDivider(text: 'Belum punya akun?'),
                      const SizedBox(height: 18),
                      ChunkyButton(
                        label: 'Buat akun baru',
                        variant: ChunkyButtonVariant.neutral,
                        height: 54,
                        borderRadius: AppRadius.r14,
                        onTap: c.isSubmitting
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const RegisterScreen(),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (kDemoAuth) const _DemoAccounts(),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
              child: Text(
                'SDG 2 Tanpa Kelaparan\nSDG 12 Konsumsi Bertanggung Jawab',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown while kDemoAuth is on: the offline demo accounts.
class _DemoAccounts extends StatelessWidget {
  const _DemoAccounts();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(AppRadius.r16),
        ),
        child: Text(
          'Mode demo (tanpa server) · kata sandi: demo1234\n'
          'mahasiswa@bagirasa.com\n'
          'donatur@bagirasa.com\n'
          'dual@bagirasa.com (dua peran)',
          style: AppTextStyles.caption.copyWith(
            fontSize: 13,
            height: 1.5,
            color: AppColors.primaryDeep,
          ),
        ),
      ),
    );
  }
}
