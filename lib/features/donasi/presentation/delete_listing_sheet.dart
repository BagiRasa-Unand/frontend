import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/chunky_button.dart';
import '../../klaim/data/claim_repository.dart';
import '../data/food_listing.dart';
import '../data/food_listing_repository.dart';

/// Asks for confirmation, then deletes [listing]. A listing with portions
/// already claimed cannot be deleted; the sheet then only explains why.
Future<void> showDeleteListingSheet(
  BuildContext context,
  FoodListing listing,
) async {
  final repository = context.read<FoodListingRepository>();
  final pendingClaims = context.read<ClaimRepository>().pendingCountFor(
    listing.id,
  );

  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.overlay,
    builder: (_) =>
        _DeleteListingSheet(listing: listing, pendingClaims: pendingClaims),
  );

  if (confirmed != true || !context.mounted) return;

  if (!repository.delete(listing.id)) {
    AppSnackBar.show(
      context,
      AppSnackBar.create(
        content: const Text('Donasi tidak dapat dihapus'),
        tone: AppSnackBarTone.error,
      ),
    );
    return;
  }

  Navigator.of(context).maybePop();
  AppSnackBar.show(
    context,
    AppSnackBar.create(content: const Text('Donasi dihapus')),
  );
}

class _DeleteListingSheet extends StatelessWidget {
  const _DeleteListingSheet({
    required this.listing,
    required this.pendingClaims,
  });

  final FoodListing listing;
  final int pendingClaims;

  bool get _isBlocked => listing.claimedQuantity > 0;

  @override
  Widget build(BuildContext context) {
    final blocked = _isBlocked;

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
                    decoration: BoxDecoration(
                      color: blocked
                          ? AppColors.neutralButton
                          : AppColors.dangerSoft,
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
                  blocked ? 'Donasi tidak bisa dihapus' : 'Hapus donasi ini?',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.heroTitle,
                ),
                const SizedBox(height: 4),
                Text(
                  listing.name,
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
                  blocked
                      ? '${listing.claimedQuantity} ${listing.unit} sudah diambil '
                            'mahasiswa, jadi donasi ini tetap tersimpan di riwayat.'
                      : 'Donasi ini hilang dari daftar dan tidak bisa diklaim lagi. '
                            'Tindakan ini tidak bisa dibatalkan.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 15,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (!blocked && pendingClaims > 0) ...[
                  const SizedBox(height: 16),
                  _Warning(
                    text:
                        'Ada $pendingClaims klaim yang masih menunggu. '
                        'Klaim itu akan dibatalkan otomatis.',
                  ),
                ],
                const SizedBox(height: 24),
                if (blocked)
                  ChunkyButton(
                    label: 'Mengerti',
                    height: 54,
                    borderRadius: AppRadius.r14,
                    onTap: () => Navigator.of(context).pop(false),
                  )
                else ...[
                  ChunkyButton(
                    label: 'Hapus donasi',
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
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
              text,
              style: AppTextStyles.caption.copyWith(
                fontSize: 13,
                height: 1.45,
                color: AppColors.amberDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
