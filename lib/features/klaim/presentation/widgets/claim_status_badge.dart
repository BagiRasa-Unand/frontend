import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/claim.dart';

/// Soft status pill for a claim. One style everywhere: tinted background,
/// darker text, small icon. Green = accepted, amber = waiting, red = rejected.
class ClaimStatusBadge extends StatelessWidget {
  const ClaimStatusBadge({super.key, required this.status});

  final ClaimStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, icon, background, foreground) = switch (status) {
      ClaimStatus.diterima => (
          'Diterima',
          Icons.check_circle_rounded,
          AppColors.primarySoft,
          AppColors.primaryDeep,
        ),
      ClaimStatus.menunggu => (
          'Menunggu',
          Icons.hourglass_empty_rounded,
          AppColors.amberSoft,
          AppColors.amberDark,
        ),
      ClaimStatus.antre => (
          'Antre',
          Icons.people_outline_rounded,
          AppColors.amberSoft,
          AppColors.amberDark,
        ),
      ClaimStatus.ditolak => (
          'Ditolak',
          Icons.cancel_rounded,
          AppColors.dangerSoft,
          AppColors.dangerDark,
        ),
      ClaimStatus.dibatalkan => (
          'Dibatalkan',
          Icons.do_not_disturb_alt_rounded,
          AppColors.neutralButton,
          AppColors.textSecondary,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foreground),
          const SizedBox(width: 4),
          Text(label, style: AppTextStyles.badge.copyWith(color: foreground)),
        ],
      ),
    );
  }
}
