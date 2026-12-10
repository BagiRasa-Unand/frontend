import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../logic/auth_controller.dart';
import 'auth_widgets.dart';

/// Full-screen role picker shown right after login when an account has
/// multiple roles (e.g. both Mahasiswa and Donatur).
class RolePickerScreen extends StatelessWidget {
  const RolePickerScreen({
    super.key,
    required this.controller,
    this.onSignedIn,
  });

  final AuthController controller;

  /// Optional override for widget tests that don't mount the full MainShell.
  final VoidCallback? onSignedIn;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: controller,
      child: _RolePickerBody(onSignedIn: onSignedIn),
    );
  }
}

class _RolePickerBody extends StatelessWidget {
  const _RolePickerBody({this.onSignedIn});

  final VoidCallback? onSignedIn;

  void _cancel(BuildContext context, AuthController controller) {
    if (controller.isSubmitting) return;
    controller.cancelRoleChoice();
    Navigator.of(context).pop();
  }

  Future<void> _selectRole(
    BuildContext context,
    AuthController controller,
    String role,
  ) async {
    if (controller.isSubmitting) return;
    final ok = await controller.completeLogin(role);
    if (!context.mounted) return;
    if (ok) {
      if (onSignedIn != null) {
        onSignedIn!();
      } else {
        enterApp(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AuthController>();
    final roles = c.rolesToChoose ?? const <String>[];

    return PopScope(
      canPop: !c.isSubmitting,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) c.cancelRoleChoice();
      },
      child: Scaffold(
        backgroundColor: AppColors.primaryDeep,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Material(
                    color: AppColors.surface.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.r14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.r14),
                      onTap: c.isSubmitting ? null : () => _cancel(context, c),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.surface,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Pilih Role',
                  style: AppTextStyles.largeTitle.copyWith(
                    fontSize: 28,
                    color: AppColors.cyanBright,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Akun kamu memiliki lebih dari satu role.\n'
                  'Pilih role yang ingin digunakan sekarang.',
                  style: AppTextStyles.body.copyWith(
                    fontSize: 15,
                    height: 1.45,
                    color: AppColors.surface.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 28),
                if (c.serverError != null) ...[
                  AuthErrorBanner(message: c.serverError!),
                  const SizedBox(height: 16),
                ],
                Expanded(
                  child: ListView.separated(
                    itemCount: roles.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final role = roles[index];
                      return _RoleOptionCard(
                        role: role,
                        disabled: c.isSubmitting,
                        onTap: () => _selectRole(context, c, role),
                      );
                    },
                  ),
                ),
                if (c.isSubmitting)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.surface,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Membuka akun…',
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.surface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleOptionCard extends StatelessWidget {
  const _RoleOptionCard({
    required this.role,
    required this.disabled,
    required this.onTap,
  });

  final String role;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.r24),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.r24),
        onTap: disabled ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.neutralButton,
                  borderRadius: BorderRadius.circular(AppRadius.r16),
                ),
                child: Icon(
                  roleIcon(role),
                  size: 28,
                  color: AppColors.primaryDeep,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      roleLabel(role),
                      style: AppTextStyles.sectionTitle.copyWith(
                        fontSize: 19,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      roleDescription(role),
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 13.5,
                        height: 1.35,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.neutralButton,
                  borderRadius: BorderRadius.circular(AppRadius.r12),
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  size: 20,
                  color: AppColors.primaryDeep,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
