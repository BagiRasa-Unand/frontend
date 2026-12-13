import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/chunky_button.dart';
import '../../donasi/data/food_listing.dart';
import '../../donasi/data/food_listing_repository.dart';
import '../data/claim.dart';
import '../data/claim_repository.dart';

/// What the sheet confirms: the donor accepts/rejects, or the claimant cancels.
enum ClaimDecision { accept, reject, cancel }

/// Shows the confirmation sheet for [decision] on [claim].
Future<void> showClaimDecisionSheet(
  BuildContext context,
  Claim claim,
  ClaimDecision decision,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.overlay,
    builder: (_) => ClaimDecisionSheet(claim: claim, initialDecision: decision),
  );
}

/// One question, who/what it is about, one consequence line, one action.
class ClaimDecisionSheet extends StatefulWidget {
  const ClaimDecisionSheet({
    super.key,
    required this.claim,
    required this.initialDecision,
  });

  final Claim claim;
  final ClaimDecision initialDecision;

  @override
  State<ClaimDecisionSheet> createState() => _ClaimDecisionSheetState();
}

class _ClaimDecisionSheetState extends State<ClaimDecisionSheet> {
  String? _selectedReason;

  static const List<String> _rejectReasons = [
    'Porsi sudah habis',
    'Stan tutup lebih awal',
    'Makanan tidak layak',
    'Lainnya',
  ];

  ClaimDecision get _decision => widget.initialDecision;

  void _confirm(ClaimRepository repo) {
    final claim = widget.claim;
    final (result, message) = switch (_decision) {
      ClaimDecision.accept => (
        repo.acceptClaim(claim.id, actorId: kCurrentUserId),
        'Klaim diterima',
      ),
      ClaimDecision.reject => (
        repo.rejectClaim(
          claim.id,
          actorId: kCurrentUserId,
          reason: _selectedReason,
        ),
        'Klaim ditolak',
      ),
      ClaimDecision.cancel => (
        repo.cancelClaim(claim.id, actorId: kCurrentUserId),
        'Klaim dibatalkan',
      ),
    };

    if (!result.ok) {
      // Keep the sheet open so the user can see what went wrong.
      AppSnackBar.show(
        context,
        AppSnackBar.create(
          content: Text(result.error ?? 'Terjadi kesalahan memproses klaim'),
          tone: AppSnackBarTone.error,
        ),
      );
      return;
    }
    AppSnackBar.show(context, AppSnackBar.create(content: Text(message)));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final listing = context.watch<FoodListingRepository>().getById(
      widget.claim.listingId,
    );
    final repo = context.read<ClaimRepository>();

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 480,
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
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
                Center(child: _Visual(decision: _decision)),
                const SizedBox(height: 16),
                Text(
                  _title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.heroTitle,
                ),
                const SizedBox(height: 16),
                _SubjectRow(
                  claim: widget.claim,
                  listing: listing,
                  decision: _decision,
                ),
                const SizedBox(height: 12),
                _Consequence(
                  decision: _decision,
                  claim: widget.claim,
                  listing: listing,
                ),
                if (_decision == ClaimDecision.reject) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Alasan (opsional)',
                    style: AppTextStyles.badge.copyWith(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 10,
                    children: [
                      for (final reason in _rejectReasons)
                        _ReasonChip(
                          label: reason,
                          selected: _selectedReason == reason,
                          onTap: () => setState(
                            () => _selectedReason = _selectedReason == reason
                                ? null
                                : reason,
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                ChunkyButton(
                  label: _primaryLabel,
                  variant: _decision == ClaimDecision.accept
                      ? ChunkyButtonVariant.primary
                      : ChunkyButtonVariant.danger,
                  height: 54,
                  borderRadius: AppRadius.r14,
                  onTap: () => _confirm(repo),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: Text(
                    _decision == ClaimDecision.cancel ? 'Tetap klaim' : 'Batal',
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

  String get _title => switch (_decision) {
    ClaimDecision.accept => 'Terima klaim ini?',
    ClaimDecision.reject => 'Tolak klaim ini?',
    ClaimDecision.cancel => 'Batalkan klaim ini?',
  };

  String get _primaryLabel => switch (_decision) {
    ClaimDecision.accept => 'Terima klaim',
    ClaimDecision.reject => 'Tolak klaim',
    ClaimDecision.cancel => 'Batalkan klaim',
  };
}

/// Accept: green check. Reject/cancel: worried mascot.
class _Visual extends StatelessWidget {
  const _Visual({required this.decision});

  final ClaimDecision decision;

  @override
  Widget build(BuildContext context) {
    if (decision == ClaimDecision.accept) {
      return Container(
        width: 88,
        height: 88,
        decoration: const BoxDecoration(
          color: AppColors.primarySoft,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.check_rounded,
          size: 48,
          color: AppColors.primary,
        ),
      );
    }
    return Container(
      width: 96,
      height: 96,
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: AppColors.dangerSoft,
        shape: BoxShape.circle,
      ),
      child: Image.asset('assets/images/rasi_worried.png', fit: BoxFit.contain),
    );
  }
}

/// Who (donor view) or what (claimant view) the decision is about.
class _SubjectRow extends StatelessWidget {
  const _SubjectRow({
    required this.claim,
    required this.listing,
    required this.decision,
  });

  final Claim claim;
  final FoodListing? listing;
  final ClaimDecision decision;

  @override
  Widget build(BuildContext context) {
    final forClaimant = decision == ClaimDecision.cancel;
    final unit = listing?.unit ?? 'porsi';
    final foodName = listing?.name ?? 'Donasi sudah dihapus';
    final title = forClaimant ? foodName : claim.claimantName;
    final subtitle = forClaimant
        ? '${claim.quantity} $unit'
        : '${claim.quantity} $unit · $foodName';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.r16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.surface,
            child: forClaimant
                ? const Icon(
                    Icons.restaurant_rounded,
                    size: 20,
                    color: AppColors.slate,
                  )
                : Text(
                    _initials(claim.claimantName),
                    style: AppTextStyles.chip.copyWith(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}

/// One line saying what happens next, based on real data.
class _Consequence extends StatelessWidget {
  const _Consequence({
    required this.decision,
    required this.claim,
    required this.listing,
  });

  final ClaimDecision decision;
  final Claim claim;
  final FoodListing? listing;

  @override
  Widget build(BuildContext context) {
    final unit = listing?.unit ?? 'porsi';
    final text = switch (decision) {
      // The claim already holds its portions; accepting keeps the stock.
      ClaimDecision.accept =>
        listing == null
            ? '${claim.quantity} $unit disiapkan untuk pemohon.'
            : '${claim.quantity} $unit disiapkan untuk pemohon. '
                  'Sisa donasi tetap ${listing!.quantityRemaining} $unit.',
      ClaimDecision.reject =>
        '${claim.quantity} $unit kembali ke donasi. Keputusan ini tidak bisa '
            'diubah, dan pemohon di antrean berikutnya diajukan otomatis.',
      ClaimDecision.cancel => 'Porsimu dilepas untuk mahasiswa lain. Keputusan ini tidak bisa diubah.',
    };

    return Text(
      text,
      textAlign: TextAlign.center,
      style: AppTextStyles.body.copyWith(
        fontSize: 15,
        height: 1.5,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _ReasonChip extends StatelessWidget {
  const _ReasonChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 38,
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.textPrimary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected ? AppColors.textPrimary : AppColors.border,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: selected ? AppColors.indigoDark : AppColors.border,
              blurRadius: 0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTextStyles.chip.copyWith(
                fontSize: 13,
                color: selected ? AppColors.surface : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
