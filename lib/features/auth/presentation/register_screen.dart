import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/chunky_button.dart';
import '../logic/auth_controller.dart';
import 'auth_widgets.dart';

/// Daftar — three short steps with a lesson-style progress bar:
/// choose a role, tell us who you are, secure the account.
/// Submits to POST /auth/register.
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key, this.controller});

  /// Injectable for tests.
  final AuthController? controller;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => controller ?? AuthController(),
      child: const _RegisterBody(),
    );
  }
}

class _RegisterBody extends StatefulWidget {
  const _RegisterBody();

  @override
  State<_RegisterBody> createState() => _RegisterBodyState();
}

class _RegisterBodyState extends State<_RegisterBody> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  int _step = 0;
  Timer? _emailDebounce;
  String _lastCheckedEmail = '';

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() {})); // live strength meter
  }

  @override
  void dispose() {
    _emailDebounce?.cancel();
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _onEmailChanged(String value) {
    final c = context.read<AuthController>();
    c.clearError('email');
    final normalized = value.trim().toLowerCase();
    if (normalized != _lastCheckedEmail) {
      c.clearExistingAccount();
    }
    _emailDebounce?.cancel();
    _emailDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) _lookupExistingEmail();
    });
  }

  Future<void> _lookupExistingEmail() async {
    final c = context.read<AuthController>();
    final normalized = _email.text.trim().toLowerCase();
    if (normalized == _lastCheckedEmail) return;
    _lastCheckedEmail = normalized;
    final info = await c.lookupEmail(normalized);
    if (!mounted || info == null) return;
    if (_name.text.trim().isEmpty) {
      _name.text = info.fullName;
    }
    if (_phone.text.trim().isEmpty && info.phone.isNotEmpty) {
      _phone.text = info.phone;
    }
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
    } else {
      setState(() => _step--);
    }
  }

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    final c = context.read<AuthController>();
    if (_step == 0) {
      setState(() => _step = 1);
      return;
    }
    if (_step == 1) {
      _emailDebounce?.cancel();
      final normalized = _email.text.trim().toLowerCase();
      if (normalized != _lastCheckedEmail) {
        await _lookupExistingEmail();
        if (!mounted) return;
      }
      final ok = c.validateIdentity(
        fullName: _name.text,
        email: _email.text,
        phone: _phone.text,
      );
      if (ok) setState(() => _step = 2);
      return;
    }
    final ok = await c.register(
      fullName: _name.text,
      email: _email.text,
      phone: _phone.text,
      password: _password.text,
    );
    if (!mounted) return;
    if (ok) {
      enterApp(context);
    } else if (c.firstErrorStep != null && c.firstErrorStep! < _step) {
      setState(() => _step = c.firstErrorStep!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AuthController>();
    final isLast = _step == AuthController.registerSteps - 1;

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              _TopBar(step: _step, onBack: _back),
              Expanded(
                child: AutofillGroup(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween(
                              begin: const Offset(0.04, 0),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: KeyedSubtree(
                          key: ValueKey(_step),
                          child: switch (_step) {
                            0 => _RoleStep(controller: c),
                            1 => _IdentityStep(
                              controller: c,
                              name: _name,
                              email: _email,
                              phone: _phone,
                              onEmailChanged: _onEmailChanged,
                              onDone: _next,
                            ),
                            _ => _PasswordStep(
                              controller: c,
                              password: _password,
                              email: _email.text.trim().toLowerCase(),
                              showPassword: _showPassword,
                              onToggle: () => setState(
                                () => _showPassword = !_showPassword,
                              ),
                              onEditAccount: () => setState(() => _step = 0),
                              onDone: _next,
                            ),
                          },
                        ),
                      ),
                      if (c.serverError != null) ...[
                        const SizedBox(height: 16),
                        AuthErrorBanner(message: c.serverError!),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  children: [
                    ChunkyButton(
                      label: c.isSubmitting
                          ? 'Memproses…'
                          : isLast
                          ? 'Daftar'
                          : 'Lanjut',
                      height: 54,
                      borderRadius: AppRadius.r14,
                      onTap: c.isSubmitting ? null : _next,
                    ),
                    if (_step == 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Sudah punya akun?',
                              style: AppTextStyles.body.copyWith(
                                fontSize: 15,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primaryDeep,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                              ),
                              child: Text(
                                'Masuk',
                                style: AppTextStyles.body.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDeep,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Back button, a thick rounded progress bar and the step count.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.step, required this.onBack});

  final int step;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final progress = (step + 1) / AuthController.registerSteps;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 20, 0),
      child: Row(
        children: [
          Tooltip(
            message: 'Kembali',
            child: Material(
              color: AppColors.surface,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onBack,
                customBorder: const CircleBorder(),
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.arrow_back_rounded,
                    size: 22,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              label: 'Langkah ${step + 1} dari ${AuthController.registerSteps}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: progress),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  builder: (_, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 12,
                    backgroundColor: AppColors.border,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${step + 1}/${AuthController.registerSteps}',
            style: AppTextStyles.body.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepTitle extends StatelessWidget {
  const _StepTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTextStyles.largeTitle.copyWith(fontSize: 26, height: 1.2),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: AppTextStyles.body.copyWith(
            fontSize: 15,
            height: 1.4,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

// ── Step 1: role ────────────────────────────────────────────────────────────

class _RoleStep extends StatelessWidget {
  const _RoleStep({required this.controller});

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepTitle(
          title: 'Kamu bergabung sebagai apa?',
          subtitle:
              'Boleh pilih keduanya. Nanti kamu bisa pindah akun dari Profil.',
        ),
        for (final role in AccountRole.values) ...[
          RoleChoiceCard(
            icon: roleIcon(role.apiValue),
            title: roleLabel(role.apiValue),
            description: roleDescription(role.apiValue),
            selected: controller.hasRole(role),
            onTap: () => controller.toggleRole(role),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

// ── Step 2: identity ────────────────────────────────────────────────────────

class _IdentityStep extends StatelessWidget {
  const _IdentityStep({
    required this.controller,
    required this.name,
    required this.email,
    required this.phone,
    required this.onEmailChanged,
    required this.onDone,
  });

  final AuthController controller;
  final TextEditingController name;
  final TextEditingController email;
  final TextEditingController phone;
  final ValueChanged<String> onEmailChanged;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final donor = controller.isDonorOnly;
    final existing = controller.existingAccount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StepTitle(
          title: 'Kenalan dulu, yuk',
          subtitle: donor
              ? 'Nama ini tampil di setiap donasi yang kamu bagikan.'
              : 'Nama ini dilihat donatur saat kamu mengklaim makanan.',
        ),
        if (existing != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.r14),
            ),
            child: Text(
              'Email sudah terdaftar (${existing.roles.map(roleLabel).join(' & ')}). '
              'Nama dan nomor HP diisi otomatis — mengubahnya akan ditolak.',
              style: AppTextStyles.caption.copyWith(
                fontSize: 13,
                height: 1.35,
                color: AppColors.primaryDeep,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        AuthTextField(
          label: donor ? 'Nama usaha atau nama kamu' : 'Nama lengkap',
          hint: donor ? 'Contoh: Kantin Bu Siti' : 'Nama sesuai KTM',
          icon: donor ? Icons.storefront_rounded : Icons.person_outline_rounded,
          controller: name,
          error: controller.errorFor('name'),
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          onChanged: (_) => controller.clearError('name'),
        ),
        const SizedBox(height: 16),
        AuthTextField(
          label: 'Email',
          hint: 'nama@email.com',
          icon: Icons.mail_outline_rounded,
          controller: email,
          error: controller.errorFor('email'),
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          onChanged: onEmailChanged,
        ),
        const SizedBox(height: 16),
        AuthTextField(
          label: 'Nomor HP (opsional)',
          hint: '08xxxxxxxxxx',
          icon: Icons.phone_outlined,
          controller: phone,
          error: controller.errorFor('phone'),
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.telephoneNumber],
          onChanged: (_) => controller.clearError('phone'),
          onSubmitted: (_) => onDone(),
        ),
      ],
    );
  }
}

// ── Step 3: password ────────────────────────────────────────────────────────

class _PasswordStep extends StatelessWidget {
  const _PasswordStep({
    required this.controller,
    required this.password,
    required this.email,
    required this.showPassword,
    required this.onToggle,
    required this.onEditAccount,
    required this.onDone,
  });

  final AuthController controller;
  final TextEditingController password;
  final String email;
  final bool showPassword;
  final VoidCallback onToggle;
  final VoidCallback onEditAccount;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final pw = password.text;
    final strength = AuthController.passwordStrength(pw);
    final both = controller.roles.length > 1;
    final donor = controller.isDonorOnly;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StepTitle(
          title: 'Amankan akunmu',
          subtitle: controller.existingAccount != null
              ? 'Masukkan kata sandi akunmu untuk menambahkan peran baru.'
              : 'Buat kata sandi untuk masuk ke BagiRasa.',
        ),
        // What is about to be created, with a way back to change it.
        Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.r16),
          ),
          child: Row(
            children: [
              Icon(
                both
                    ? Icons.people_alt_rounded
                    : donor
                    ? Icons.storefront_rounded
                    : Icons.school_rounded,
                size: 22,
                color: AppColors.primaryDeep,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      controller.rolesLabel,
                      style: AppTextStyles.body.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onEditAccount,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryDeep,
                ),
                child: Text(
                  'Ubah',
                  style: AppTextStyles.body.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDeep,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        AuthTextField(
          label: 'Kata sandi',
          hint: 'Buat kata sandi',
          icon: Icons.lock_outline_rounded,
          controller: password,
          error: controller.errorFor('password'),
          obscureText: !showPassword,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
          onChanged: (_) => controller.clearError('password'),
          onSubmitted: (_) => onDone(),
          trailing: PasswordToggle(visible: showPassword, onTap: onToggle),
        ),
        const SizedBox(height: 14),
        _StrengthMeter(strength: strength),
        const SizedBox(height: 14),
        _Rule(
          met: AuthController.meetsMinLength(pw),
          text: 'Minimal ${AuthController.minPasswordLength} karakter',
        ),
        _Rule(
          met: AuthController.mixesLettersAndDigits(pw),
          text: 'Gabungan huruf dan angka',
        ),
        _Rule(
          met: AuthController.hasUpperOrSymbol(pw),
          text: 'Huruf besar atau simbol (lebih kuat)',
        ),
      ],
    );
  }
}

class _StrengthMeter extends StatelessWidget {
  const _StrengthMeter({required this.strength});

  /// 0 (empty) to 3 (strong).
  final int strength;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (strength) {
      0 => ('', AppColors.border),
      1 => ('Lemah', AppColors.danger),
      2 => ('Cukup', AppColors.amber),
      _ => ('Kuat', AppColors.primary),
    };
    return Row(
      children: [
        for (var i = 1; i <= 3; i++) ...[
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 6,
              decoration: BoxDecoration(
                color: i <= strength ? color : AppColors.border,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ),
          if (i < 3) const SizedBox(width: 6),
        ],
        SizedBox(
          width: 56,
          child: Text(
            label,
            textAlign: TextAlign.right,
            style: AppTextStyles.body.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule({required this.met, required this.text});

  final bool met;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Row(
        children: [
          Icon(
            met
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 18,
            color: met ? AppColors.primary : AppColors.handle,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: AppTextStyles.body.copyWith(
              fontSize: 14,
              color: met ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
