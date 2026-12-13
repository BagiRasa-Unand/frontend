import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/chunky_button.dart';
import '../data/pickup_point.dart';
import '../data/pickup_point_repository.dart';

/// Asks for confirmation, then deletes [point] from [PickupPointRepository].
Future<void> showDeletePickupPointSheet(
  BuildContext context,
  PickupPoint point,
) async {
  final repo = context.read<PickupPointRepository>();

  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.overlay,
    builder: (_) => _DeleteSheet(point: point),
  );

  if (confirmed != true || !context.mounted) return;
  repo.delete(point.id);
  AppSnackBar.show(
    context,
    AppSnackBar.create(content: const Text('Titik pengambilan dihapus')),
  );
}

/// Mascot, one question, the point's name, an optional warning, two actions.
class _DeleteSheet extends StatelessWidget {
  const _DeleteSheet({required this.point});

  final PickupPoint point;

  @override
  Widget build(BuildContext context) {
    final activeCount = point.activeListingCount;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.r28),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.handle,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: Container(
                    width: 104,
                    height: 104,
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: AppColors.dangerSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(
                      'assets/images/rasi_worried.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Hapus titik ini?',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.heroTitle,
                ),
                const SizedBox(height: 4),
                Text(
                  point.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Titik ini tidak bisa dipilih lagi untuk donasi. '
                  'Tindakan ini tidak bisa dibatalkan.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 15,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (activeCount > 0) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.amberSoft,
                      borderRadius: BorderRadius.circular(AppRadius.r16),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: AppColors.amberDark,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Masih ada $activeCount donasi aktif di titik ini. '
                            'Mahasiswa yang sudah klaim mungkin sedang menuju ke sini.',
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 13,
                              height: 1.45,
                              color: AppColors.amberDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                ChunkyButton(
                  label: 'Hapus titik',
                  variant: ChunkyButtonVariant.danger,
                  height: 54,
                  borderRadius: AppRadius.r14,
                  onTap: () => Navigator.of(context).pop(true),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: Text(
                    'Batal',
                    style: AppTextStyles.button.copyWith(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                    ),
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
