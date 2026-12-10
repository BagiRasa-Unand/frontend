import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../donasi/data/food_listing_repository.dart';
import '../../lokasi/data/pickup_point_repository.dart';
import '../data/claim.dart';
import '../data/claim_repository.dart';
import '../logic/claim_tab_controller.dart';
import 'claim_history_screen.dart';
import 'widgets/claim_card.dart';
import 'widgets/incoming_claim_row.dart';

/// Tab Klaim — large title, optional impact line, a segmented control
/// (Klaim saya / Permintaan masuk for donors), then the list.
class ClaimTabScreen extends StatelessWidget {
  const ClaimTabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ClaimTabController>(
      create: (ctx) => ClaimTabController(
        claimRepo: ctx.read<ClaimRepository>(),
        foodRepo: ctx.read<FoodListingRepository>(),
        pickupRepo: ctx.read<PickupPointRepository>(),
      ),
      child: const _ClaimTabBody(),
    );
  }
}

class _ClaimTabBody extends StatelessWidget {
  const _ClaimTabBody();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ClaimTabController>();
    final saved = controller.mySavedPortions;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            _Header(
              onHistory: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ClaimHistoryScreen()),
              ),
            ),
            if (saved > 0) ...[
              const SizedBox(height: 16),
              _ImpactLine(portions: saved),
            ],
            if (kIsDonor) ...[
              const SizedBox(height: 20),
              _SegmentedControl(
                selected: controller.selectedSegment,
                pendingCount: controller.incomingPendingCount,
                onChanged: controller.setSegment,
              ),
            ],
            if (kShowDemoControls) _DemoControls(controller: controller),
            const SizedBox(height: 20),
            if (controller.selectedSegment == 0)
              _MyClaims(controller: controller)
            else
              _IncomingClaims(controller: controller),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Header & summary
// ─────────────────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header({required this.onHistory});

  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text('Klaim', style: AppTextStyles.largeTitle)),
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: InkWell(
            onTap: onHistory,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.history_rounded, size: 18, color: AppColors.textPrimary),
                  const SizedBox(width: 6),
                  Text('Riwayat',
                      style: AppTextStyles.chip.copyWith(fontSize: 14)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ImpactLine extends StatelessWidget {
  const _ImpactLine({required this.portions});

  final int portions;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.r16),
      ),
      child: Row(
        children: [
          const Icon(Icons.eco_rounded, size: 18, color: AppColors.primaryDeep),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'Kamu sudah menyelamatkan '),
                TextSpan(
                  text: '$portions porsi',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const TextSpan(text: ' makanan'),
              ]),
              style: AppTextStyles.body.copyWith(color: AppColors.primaryDeep),
            ),
          ),
        ],
      ),
    );
  }
}

/// Neutral track; the selected segment is white with a 3D bottom edge.
class _SegmentedControl extends StatelessWidget {
  const _SegmentedControl({
    required this.selected,
    required this.pendingCount,
    required this.onChanged,
  });

  final int selected;
  final int pendingCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(AppRadius.r14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _segment(0, 'Klaim saya'),
          const SizedBox(width: 4),
          _segment(1, 'Permintaan masuk', badge: pendingCount),
        ],
      ),
    );
  }

  Widget _segment(int index, String label, {int badge = 0}) {
    final isSelected = selected == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(index),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: const EdgeInsets.only(bottom: 2),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.r12),
            boxShadow: isSelected
                ? const [
                    BoxShadow(color: AppColors.handle, blurRadius: 0, offset: Offset(0, 2)),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.chip.copyWith(
                    fontSize: 14,
                    color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                ),
              ),
              if (badge > 0) ...[
                const SizedBox(width: 6),
                Container(
                  constraints: const BoxConstraints(minWidth: 20),
                  height: 20,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text('$badge',
                      style: AppTextStyles.badge.copyWith(color: AppColors.surface)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Lists
// ─────────────────────────────────────────────────────────────────────────────

class _MyClaims extends StatelessWidget {
  const _MyClaims({required this.controller});

  final ClaimTabController controller;

  @override
  Widget build(BuildContext context) {
    final claims = controller.myClaims;
    if (claims.isEmpty) {
      return const _EmptyState(
        title: 'Belum ada klaim aktif',
        subtitle: 'Klaim makanan dari Beranda, nanti statusnya muncul di sini.',
      );
    }
    return Column(
      children: [
        for (final claim in claims)
          if (controller.getListing(claim.listingId) case final listing?)
            ClaimCard(
              claim: claim,
              listing: listing,
              pickupPoint: controller.getPickupPoint(listing.pickupPointId),
              queuePosition: controller.getQueuePosition(claim.id),
              now: controller.now,
              onCancel: () => controller.cancelClaim(context, claim.id),
            ),
      ],
    );
  }
}

class _IncomingClaims extends StatelessWidget {
  const _IncomingClaims({required this.controller});

  final ClaimTabController controller;

  @override
  Widget build(BuildContext context) {
    final grouped = controller.groupedIncomingClaims;
    final pendingTab = controller.incomingFilterIndex == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _FilterChip(
              label: 'Perlu diputuskan',
              selected: pendingTab,
              onTap: () => controller.setIncomingFilter(0),
            ),
            const SizedBox(width: 8),
            _FilterChip(
              label: 'Sudah diputuskan',
              selected: !pendingTab,
              onTap: () => controller.setIncomingFilter(1),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (grouped.isEmpty)
          _EmptyState(
            title: 'Tidak ada permintaan',
            subtitle: pendingTab
                ? 'Belum ada klaim yang perlu kamu putuskan.'
                : 'Belum ada klaim yang sudah kamu putuskan.',
          )
        else
          for (final entry in grouped.entries)
            _DonationGroup(
              name: controller.getListing(entry.key)?.name ?? 'Donasi',
              remaining: controller.getListing(entry.key)?.quantityRemaining,
              claims: entry.value,
              queuePositionOf: controller.getQueuePosition,
            ),
      ],
    );
  }
}

class _DonationGroup extends StatelessWidget {
  const _DonationGroup({
    required this.name,
    required this.remaining,
    required this.claims,
    required this.queuePositionOf,
  });

  final String name;
  final int? remaining;
  final List<Claim> claims;
  final int? Function(String claimId) queuePositionOf;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardTitle
                        .copyWith(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
              if (remaining != null)
                Text('Sisa $remaining porsi',
                    style: AppTextStyles.caption.copyWith(fontSize: 13)),
            ],
          ),
          for (final claim in claims) ...[
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Divider(height: 1, thickness: 1, color: AppColors.border),
            ),
            IncomingClaimRow(claim: claim, queuePosition: queuePositionOf(claim.id)),
          ],
        ],
      ),
    );
  }
}

/// Duolingo-style chip, same as Beranda's category chips.
class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});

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
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: [
            BoxShadow(
              color: selected ? AppColors.primaryDark : AppColors.border,
              blurRadius: 0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(label,
            style: AppTextStyles.chip.copyWith(
              fontSize: 13,
              color: selected ? AppColors.surface : AppColors.textPrimary,
            )),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
      child: Column(
        children: [
          Container(
            width: 140,
            height: 140,
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: Image.asset('assets/images/rasi_empty.png', fit: BoxFit.contain),
          ),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: AppTextStyles.sectionTitle),
          const SizedBox(height: 6),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                  fontSize: 15, height: 1.5, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Demo-only controls (kShowDemoControls)
// ─────────────────────────────────────────────────────────────────────────────

class _DemoControls extends StatelessWidget {
  const _DemoControls({required this.controller});

  final ClaimTabController controller;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      ActionChip(
        label: Text(controller.simulateEmpty ? 'Demo: tampilkan data' : 'Demo: kosongkan'),
        onPressed: controller.toggleSimulateEmpty,
      ),
      if (controller.selectedSegment == 0)
        for (final claim in controller.myClaims.where((c) => c.status == ClaimStatus.menunggu))
          if (controller.getListing(claim.listingId) case final listing?) ...[
            ActionChip(
              label: Text('Demo: terima #${claim.seq}'),
              onPressed: () => controller.simulateAccept(context, claim.id, listing.donorId),
            ),
            ActionChip(
              label: Text('Demo: tolak #${claim.seq}'),
              onPressed: () => controller.simulateReject(context, claim.id, listing.donorId),
            ),
          ]
      else ...[
        ActionChip(
          label: const Text('Demo: klaim masuk 1 porsi'),
          onPressed: () => controller.simulateIncomingClaim(context, fullStock: false),
        ),
        ActionChip(
          label: const Text('Demo: klaim masuk stok penuh'),
          onPressed: () => controller.simulateIncomingClaim(context, fullStock: true),
        ),
      ],
      ActionChip(
        label: const Text('Demo: picu pengingat'),
        onPressed: () => controller.triggerReminder(context),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(spacing: 8, runSpacing: 8, children: chips),
    );
  }
}
