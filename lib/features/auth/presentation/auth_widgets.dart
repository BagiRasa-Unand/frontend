import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/main_shell.dart';
import '../../../main.dart';
import '../../donasi/data/food_listing_repository.dart';
import '../../klaim/data/claim_repository.dart';
import '../../lokasi/data/pickup_point_repository.dart';
import '../../notifikasi/data/notification_repository.dart';

/// Soft green header with the logo mark, wordmark and tagline, plus two
/// faint circles for depth. The form card overlaps its rounded bottom.
class AuthHero extends StatelessWidget {
  const AuthHero({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(AppRadius.r28 + 4),
      ),
      child: Container(
        color: AppColors.primarySoft,
        child: Stack(
          children: [
            Positioned(
              top: -60,
              right: -40,
              child: _Circle(
                size: 180,
                color: AppColors.primary.withValues(alpha: 0.10),
              ),
            ),
            Positioned(
              bottom: -30,
              left: -50,
              child: _Circle(
                size: 140,
                color: AppColors.primary.withValues(alpha: 0.07),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 64),
                child: Center(
                  child: Column(
                    children: [
                      Image.asset('assets/images/logo_splash.png', width: 132),
                      const SizedBox(height: 14),
                      Text.rich(
                        const TextSpan(
                          children: [
                            TextSpan(text: 'Bagi'),
                            TextSpan(
                              text: 'Rasa',
                              style: TextStyle(color: AppColors.primary),
                            ),
                          ],
                        ),
                        style: AppTextStyles.largeTitle.copyWith(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Makanan berlebih di kampus, sampai ke yang membutuhkan.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.body.copyWith(
                          fontSize: 14,
                          height: 1.4,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// White rounded card holding a form.
class AuthCard extends StatelessWidget {
  const AuthCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r24),
        boxShadow: const [
          BoxShadow(
            color: AppColors.sheetShadow,
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Filled text field with a label, leading icon, green focus ring and an
/// inline error, styled like the app's chips and buttons.
class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    this.error,
    this.onChanged,
    this.onSubmitted,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.trailing,
    this.autofocus = false,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final String? error;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final Widget? trailing;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final hasError = error != null;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.r14),
      borderSide: BorderSide(color: color, width: 2),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            label,
            style: AppTextStyles.body.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: hasError ? AppColors.error : AppColors.textPrimary,
            ),
          ),
        ),
        TextField(
          controller: controller,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          autofocus: autofocus,
          style: AppTextStyles.body.copyWith(
            fontSize: 16,
            color: AppColors.textPrimary,
          ),
          cursorColor: AppColors.primary,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.body.copyWith(
              fontSize: 16,
              color: AppColors.slate,
            ),
            filled: true,
            fillColor: hasError
                ? AppColors.dangerSoft
                : AppColors.neutralButton,
            prefixIcon: Icon(
              icon,
              size: 20,
              color: hasError ? AppColors.error : AppColors.slate,
            ),
            suffixIcon: trailing,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            enabledBorder: border(
              hasError ? AppColors.error : AppColors.neutralButton,
            ),
            focusedBorder: border(
              hasError ? AppColors.error : AppColors.primary,
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 6),
            child: Text(
              error!,
              style: AppTextStyles.caption.copyWith(
                fontSize: 13,
                color: AppColors.error,
              ),
            ),
          ),
      ],
    );
  }
}

/// Server message with the worried Rasi mascot, Duolingo style.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: BorderRadius.circular(AppRadius.r16),
        ),
        child: Row(
          children: [
            Image.asset(
              'assets/images/rasi_worried.png',
              width: 44,
              height: 44,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.body.copyWith(
                  fontSize: 14,
                  height: 1.35,
                  color: AppColors.dangerDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Eye button that toggles password visibility.
class PasswordToggle extends StatelessWidget {
  const PasswordToggle({super.key, required this.visible, required this.onTap});

  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: visible ? 'Sembunyikan kata sandi' : 'Tampilkan kata sandi',
      onPressed: onTap,
      icon: Icon(
        visible ? Icons.visibility_off_rounded : Icons.visibility_rounded,
        size: 20,
        color: AppColors.slate,
      ),
    );
  }
}

/// Thin line with a centred word, e.g. "Belum punya akun?".
class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.border, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            text,
            style: AppTextStyles.caption.copyWith(fontSize: 13),
          ),
        ),
        const Expanded(child: Divider(color: AppColors.border, thickness: 1)),
      ],
    );
  }
}

/// Replaces the whole stack with the app after a successful login/register,
/// reloading the shared repositories with the new user's token (they first
/// loaded before anyone signed in) and registering this device for push.
void enterApp(BuildContext context) {
  _reloadForSignedInUser(context);
  Navigator.of(context).pushAndRemoveUntil(
    PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, _, _) => const MainShell(),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    ),
    (_) => false,
  );
}

void _reloadForSignedInUser(BuildContext context) {
  T? find<T>() {
    try {
      return Provider.of<T>(context, listen: false);
    } catch (_) {
      return null; // not provided (e.g. in widget tests)
    }
  }

  find<FoodListingRepository>()?.fetchFromApi();
  find<PickupPointRepository>()?.fetchFromApi();
  find<NotificationRepository>()?.fetchFromApi();
  find<ClaimRepository>()?.syncFromBackend();
  try {
    notificationService.syncDeviceToken();
  } catch (_) {
    // Firebase is not initialised (tests, web preview): nothing to register.
  }
}

/// Duolingo-style choice card: soft green fill, green outline and a chunky
/// bottom edge when picked.
class RoleChoiceCard extends StatelessWidget {
  const RoleChoiceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.r20),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: selected ? AppColors.primary : AppColors.border,
                blurRadius: 0,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: selected ? AppColors.surface : AppColors.neutralButton,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 26,
                  color: selected ? AppColors.primaryDeep : AppColors.slate,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.body.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 14,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 24,
                color: selected ? AppColors.primary : AppColors.handle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Icon and one line for a backend role, shared by the role cards.
IconData roleIcon(String role) =>
    role == 'DONATUR' ? Icons.storefront_rounded : Icons.school_rounded;

String roleDescription(String role) => role == 'DONATUR'
    ? 'Bagikan makanan berlebih dan putuskan permintaan yang masuk.'
    : 'Temukan makanan berlebih di sekitar kampus dan klaim porsimu.';

/// Bottom sheet to switch between an account's roles from Profil ("Pindah akun").
/// Shows selectable "Akun Mahasiswa" / "Akun Donatur" cards and confirms via
/// explicit Batal / Konfirmasi buttons. Returns the picked role, or null.
Future<String?> showRolePickerSheet(
  BuildContext context, {
  required List<String> roles,
  String title = 'Pilih akun yang ingin kamu gunakan',
  String? subtitle,
  String? current,
}) {
  var selected = current ?? (roles.isNotEmpty ? roles.first : null);
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r28)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.handle,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              if (subtitle != null && subtitle.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 13.5,
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              for (final role in roles) ...[
                _SwitchAccountOptionTile(
                  role: role,
                  selected: role == selected,
                  onTap: () => setModalState(() => selected = role),
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        side: const BorderSide(
                          color: AppColors.border,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        foregroundColor: AppColors.textPrimary,
                      ),
                      child: Text(
                        'Batal',
                        style: AppTextStyles.button.copyWith(
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: selected == null
                          ? null
                          : () => Navigator.of(ctx).pop(selected),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        elevation: 0,
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                      child: Text(
                        'Konfirmasi',
                        style: AppTextStyles.button.copyWith(fontSize: 15),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SwitchAccountOptionTile extends StatelessWidget {
  const _SwitchAccountOptionTile({
    required this.role,
    required this.selected,
    required this.onTap,
  });

  final String role;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.surface : AppColors.neutralButton,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r16),
        side: BorderSide(
          color: selected ? AppColors.primary : Colors.transparent,
          width: 1.8,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.r16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primarySoft : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.r12),
                ),
                child: Icon(
                  roleIcon(role),
                  size: 21,
                  color: selected ? AppColors.primaryDeep : AppColors.slate,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Akun ${roleLabel(role)}',
                  style: AppTextStyles.body.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 24,
                  color: AppColors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
