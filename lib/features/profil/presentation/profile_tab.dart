import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../auth/logic/auth_controller.dart';
import '../../auth/presentation/auth_widgets.dart';
import '../../auth/presentation/login_screen.dart';
import '../../donasi/data/food_listing_repository.dart';
import '../../donasi/presentation/donation_history_screen.dart';
import '../../klaim/data/claim_repository.dart';
import '../../klaim/presentation/claim_history_screen.dart';
import '../../lokasi/data/pickup_point_repository.dart';
import '../../lokasi/logic/pickup_point_list_notifier.dart';
import '../../lokasi/presentation/pickup_point_list_screen.dart';
import '../../notifikasi/data/notification_repository.dart';
import '../../notifikasi/presentation/notification_screen.dart';

/// Profil — who you are, two real numbers, and the places you manage.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSession.instance,
      builder: (context, _) {
        final listings = context.watch<FoodListingRepository>();
        // Donors: portions shared from their listings (same number as Riwayat
        // donasi). Students: portions from their accepted claims.
        final saved = kIsDonor
            ? listings.statsFor(kCurrentUserId).totalSaved
            : context.watch<ClaimRepository>().totalAcceptedQuantity(
                kCurrentUserId,
              );
        final donations = listings.getByDonor(kCurrentUserId).length;
        final today = DateTime.now();
        final perDay = context.watch<ClaimRepository>().acceptedPortionsByDay(
          kCurrentUserId,
          asDonor: kIsDonor,
          today: today,
        );
        final unread = context.watch<NotificationRepository>().unreadCount;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Text('Profil', style: AppTextStyles.largeTitle),
                const SizedBox(height: 20),
                const _IdentityCard(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _Stat(
                        value: '$saved',
                        label: kIsDonor
                            ? 'porsi dibagikan'
                            : 'porsi diselamatkan',
                      ),
                    ),
                    if (kIsDonor) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: _Stat(
                          value: '$donations',
                          label: 'donasi dibuat',
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                _SavedChart(perDay: perDay, today: today, donor: kIsDonor),
                const SizedBox(height: 24),
                if (kIsDonor)
                  FormSection(
                    title: 'Donasi',
                    child: FormGroup(
                      dividerIndent: 64,
                      children: [
                        _MenuRow(
                          icon: Icons.storefront_rounded,
                          label: 'Titik pengambilan',
                          onTap: () => _openPickupPoints(context),
                        ),
                        _MenuRow(
                          icon: Icons.volunteer_activism_rounded,
                          label: 'Riwayat donasi',
                          onTap: () =>
                              _push(context, const DonationHistoryScreen()),
                        ),
                      ],
                    ),
                  ),
                FormSection(
                  title: 'Aktivitas',
                  child: FormGroup(
                    dividerIndent: 64,
                    children: [
                      if (!kIsDonor)
                        _MenuRow(
                          icon: Icons.history_rounded,
                          label: 'Riwayat klaim',
                          onTap: () =>
                              _push(context, const ClaimHistoryScreen()),
                        ),
                      _MenuRow(
                        icon: Icons.notifications_rounded,
                        label: 'Notifikasi',
                        badge: unread,
                        onTap: () => _push(context, const NotificationScreen()),
                      ),
                    ],
                  ),
                ),
                if (AppSession.instance.hasMultipleRoles)
                  FormSection(
                    title: 'Akun',
                    child: FormGroup(
                      children: [
                        _MenuRow(
                          icon: Icons.swap_horiz_rounded,
                          label: 'Pindah akun',
                          trailingText: AppSession.instance.isDonor
                              ? 'ke Mahasiswa'
                              : 'ke Donatur',
                          onTap: () => _switchRole(context),
                        ),
                      ],
                    ),
                  ),
                if (AppSession.instance.isSignedIn)
                  FormGroup(
                    children: [
                      InkWell(
                        onTap: () => _confirmSignOut(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              'Keluar',
                              style: AppTextStyles.body.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.danger,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  /// Pindah akun: pick the other role, get a token for it, and rebuild the
  /// app so the menus follow the new role.
  Future<void> _switchRole(BuildContext context) async {
    final session = AppSession.instance;
    final role = await showRolePickerSheet(
      context,
      roles: session.roles,
      current: session.role,
      title: 'Pilih akun yang ingin kamu gunakan',
    );
    if (role == null || role == session.role || !context.mounted) return;

    final auth = AuthController();
    final ok = await auth.switchRole(role);
    if (!context.mounted) return;
    if (ok) {
      enterApp(context);
      AppSnackBar.show(
        context,
        AppSnackBar.create(
          content: Text('Sekarang kamu memakai akun ${roleLabel(role)}'),
        ),
      );
    } else {
      AppSnackBar.show(
        context,
        AppSnackBar.create(
          content: Text(auth.serverError ?? 'Gagal pindah akun. Coba lagi.'),
          tone: AppSnackBarTone.error,
        ),
      );
    }
    auth.dispose();
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r20),
        ),
        title: Text('Keluar dari akun?', style: AppTextStyles.sectionTitle),
        content: Text(
          'Kamu perlu masuk lagi untuk memakai BagiRasa.',
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Batal',
              style: AppTextStyles.body.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Keluar',
              style: AppTextStyles.body.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await AppSession.instance.signOut();
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _openPickupPoints(BuildContext context) {
    final repo = context.read<PickupPointRepository>();
    _push(
      context,
      ChangeNotifierProvider(
        create: (_) => PickupPointListNotifier(repo),
        child: const PickupPointListScreen(),
      ),
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard();

  @override
  Widget build(BuildContext context) {
    final parts = kCurrentUserName.trim().split(RegExp(r'\s+'));
    final initials = parts.length > 1
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : kCurrentUserName.isNotEmpty
        ? kCurrentUserName[0].toUpperCase()
        : '?';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r20),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Text(
              initials,
              style: AppTextStyles.sectionTitle.copyWith(
                color: AppColors.primaryDeep,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kCurrentUserName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.sectionTitle,
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    roleLabel(AppSession.instance.role),
                    if (AppSession.instance.email.isNotEmpty)
                      AppSession.instance.email,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: AppTextStyles.largeTitle.copyWith(fontSize: 28, height: 1.1),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTextStyles.caption.copyWith(fontSize: 13)),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = 0,
    this.trailingText,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppRadius.r8),
              ),
              child: Icon(icon, size: 19, color: AppColors.primaryDeep),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.body.copyWith(fontSize: 16),
              ),
            ),
            if (trailingText != null)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  trailingText!,
                  style: AppTextStyles.caption.copyWith(fontSize: 14),
                ),
              ),
            if (badge > 0)
              Container(
                constraints: const BoxConstraints(minWidth: 22),
                height: 22,
                padding: const EdgeInsets.symmetric(horizontal: 7),
                alignment: Alignment.center,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  badge > 99 ? '99+' : '$badge',
                  style: AppTextStyles.badge.copyWith(color: AppColors.surface),
                ),
              ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.slate),
          ],
        ),
      ),
    );
  }
}

/// Bar chart of accepted portions over the last seven days, today on the
/// right in solid green.
class _SavedChart extends StatelessWidget {
  const _SavedChart({
    required this.perDay,
    required this.today,
    required this.donor,
  });

  final List<int> perDay;
  final DateTime today;
  final bool donor;

  static const _days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  static const _barArea = 96.0;

  @override
  Widget build(BuildContext context) {
    final total = perDay.fold(0, (a, b) => a + b);
    final peak = perDay.fold(0, (a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  donor ? 'Porsi dibagikan' : 'Porsi diselamatkan',
                  style: AppTextStyles.body.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '7 hari terakhir',
                style: AppTextStyles.caption.copyWith(fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            total == 0
                ? 'Belum ada klaim diterima minggu ini.'
                : '$total porsi minggu ini',
            style: AppTextStyles.caption.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: _barArea + 36,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < perDay.length; i++)
                  Expanded(child: _bar(i, peak)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar(int i, int peak) {
    final value = perDay[i];
    final isToday = i == perDay.length - 1;
    final day = today.subtract(Duration(days: perDay.length - 1 - i));
    final height = peak == 0 ? 4.0 : 4 + (_barArea - 4) * value / peak;

    return Semantics(
      label: '${_days[day.weekday - 1]}: $value porsi',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            value > 0 ? '$value' : '',
            style: AppTextStyles.badge.copyWith(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Container(
            width: 22,
            height: height,
            decoration: BoxDecoration(
              color: value == 0
                  ? AppColors.neutralButton
                  : isToday
                  ? AppColors.primary
                  : AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.r8),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isToday ? 'Hari ini' : _days[day.weekday - 1],
            style: AppTextStyles.badge.copyWith(
              fontSize: 10,
              fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
              color: isToday ? AppColors.primaryDeep : AppColors.slate,
            ),
          ),
        ],
      ),
    );
  }
}
