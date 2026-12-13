import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/chunky_button.dart';
import '../../data/claim.dart';
import 'claim_decision_sheet.dart';
import 'claim_status_badge.dart';

/// One incoming claim inside a donation group: who, how many, when, and
/// Tolak / Terima for waiting claims.
class IncomingClaimRow extends StatelessWidget {
  const IncomingClaimRow({super.key, required this.claim, this.queuePosition});

  final Claim claim;
  final int? queuePosition;

  @override
  Widget build(BuildContext context) {
    final waiting = claim.status == ClaimStatus.menunggu;
    final queued = claim.status == ClaimStatus.antre;
    final initial = claim.claimantName.isNotEmpty
        ? claim.claimantName[0].toUpperCase()
        : '?';
    final meta = [
      '${claim.quantity} porsi',
      'diajukan ${_clock(claim.createdAt)}',
      if (queued) 'antrean ke-${queuePosition ?? 1}',
      if (!waiting && !queued && claim.decidedAt != null)
        'diputuskan ${_clock(claim.decidedAt!)}',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.neutralButton,
                child: Text(
                  initial,
                  style: AppTextStyles.chip.copyWith(
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      claim.claimantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardTitle.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ClaimStatusBadge(status: claim.status),
            ],
          ),
          if (waiting) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ChunkyButton(
                    label: 'Tolak',
                    height: 42,
                    edge: 3,
                    borderRadius: AppRadius.r12,
                    fillColor: AppColors.dangerSoft,
                    shadowColor: AppColors.dangerSoftShadow,
                    textColor: AppColors.dangerDark,
                    onTap: () => showClaimDecisionSheet(
                      context,
                      claim,
                      ClaimDecision.reject,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChunkyButton(
                    label: 'Terima',
                    height: 42,
                    edge: 3,
                    borderRadius: AppRadius.r12,
                    onTap: () => showClaimDecisionSheet(
                      context,
                      claim,
                      ClaimDecision.accept,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _clock(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}.${dt.minute.toString().padLeft(2, '0')}';
}
