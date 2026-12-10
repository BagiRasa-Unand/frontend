import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../donasi/data/food_listing.dart';
import '../../donasi/data/food_listing_repository.dart';
import '../../lokasi/data/pickup_point_repository.dart';
import '../data/claim.dart';
import '../data/claim_repository.dart';
import '../logic/claim_history_controller.dart';
import 'widgets/claim_card.dart';

/// Riwayat Klaim — a progress card (portions saved, badge, bar to the next
/// badge), filter chips with counts, then the claims.
class ClaimHistoryScreen extends StatelessWidget {
  const ClaimHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ClaimHistoryController(
        claimRepo: context.read<ClaimRepository>(),
        foodRepo: context.read<FoodListingRepository>(),
        pickupRepo: context.read<PickupPointRepository>(),
      ),
      child: const _HistoryBody(),
    );
  }
}

class _HistoryBody extends StatelessWidget {
  const _HistoryBody();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ClaimHistoryController>();
    final claims = controller.claims;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _TopBar(onBack: () => Navigator.of(context).pop()),
            const SizedBox(height: 20),
            _ProgressCard(controller: controller),
            const SizedBox(height: 20),
            _FilterChips(controller: controller),
            const SizedBox(height: 16),
            if (claims.isEmpty)
              _EmptyState(
                filtered: controller.filter != ClaimHistoryFilter.semua,
              )
            else
              for (final claim in claims)
                _HistoryItem(claim: claim, controller: controller),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Tooltip(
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
          ),
          Text(
            'Riwayat klaim',
            style: AppTextStyles.heading.copyWith(fontSize: 17),
          ),
        ],
      ),
    );
  }
}

/// Duolingo-style progress: big number, level pill, thick bar to next level.
class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.controller});

  final ClaimHistoryController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${controller.totalSaved} porsi',
                      style: AppTextStyles.largeTitle.copyWith(
                        fontSize: 32,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'makanan sudah kamu selamatkan',
                      style: AppTextStyles.caption.copyWith(fontSize: 14),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.emoji_events_rounded,
                      size: 16,
                      color: AppColors.primaryDeep,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      controller.levelTitle,
                      style: AppTextStyles.badge.copyWith(
                        fontSize: 13,
                        color: AppColors.primaryDeep,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _ProgressBar(value: controller.levelProgress),
          const SizedBox(height: 8),
          Text(
            'Selamatkan ${controller.remainingToNextLevel} porsi lagi untuk jadi '
            '${controller.nextLevelTitle}.',
            style: AppTextStyles.caption.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 2),
          Text(
            'Lencana naik setiap porsi yang kamu klaim diterima donatur.',
            style: AppTextStyles.caption.copyWith(
              fontSize: 12,
              color: AppColors.slate,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: SizedBox(
        height: 14,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.border),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value == 0 ? 0.04 : value,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    height: 4,
                    margin: const EdgeInsets.fromLTRB(8, 3, 8, 0),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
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

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.controller});

  final ClaimHistoryController controller;

  static const Map<ClaimHistoryFilter, String> _labels = {
    ClaimHistoryFilter.semua: 'Semua',
    ClaimHistoryFilter.diterima: 'Diterima',
    ClaimHistoryFilter.ditolak: 'Ditolak',
    ClaimHistoryFilter.dibatalkan: 'Dibatalkan',
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: [
          for (final entry in _labels.entries)
            _Chip(
              label: entry.value,
              count: controller.countFor(entry.key),
              selected: controller.filter == entry.key,
              onTap: () => controller.setFilter(entry.key),
            ),
        ],
      ),
    );
  }
}

/// Duolingo chip with a count, same family as Beranda's category chips.
class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.surface : AppColors.textPrimary;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: const EdgeInsets.only(bottom: 2),
          padding: const EdgeInsets.symmetric(horizontal: 14),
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
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppTextStyles.chip.copyWith(fontSize: 13, color: fg),
              ),
              const SizedBox(width: 6),
              Text(
                '$count',
                style: AppTextStyles.chip.copyWith(
                  fontSize: 13,
                  color: selected
                      ? AppColors.surface.withValues(alpha: 0.75)
                      : AppColors.slate,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryItem extends StatelessWidget {
  const _HistoryItem({required this.claim, required this.controller});

  final Claim claim;
  final ClaimHistoryController controller;

  @override
  Widget build(BuildContext context) {
    // A deleted donation still shows in history, labelled honestly.
    final listing =
        controller.getListing(claim.listingId) ??
        FoodListing(
          id: claim.listingId,
          donorId: '',
          donorName: '',
          name: 'Donasi sudah dihapus',
          foodType: FoodType.lainnya,
          description: '',
          quantityTotal: claim.quantity,
          quantityRemaining: 0,
          pickupPointId: '',
          createdAt: claim.createdAt,
          expiresAt: claim.createdAt,
        );
    return ClaimCard(
      claim: claim,
      listing: listing,
      pickupPoint: controller.getPickupPoint(listing.pickupPointId),
      queuePosition: controller.getQueuePosition(claim.id),
      now: controller.now,
      isHistory: true,
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filtered});

  final bool filtered;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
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
            child: Image.asset(
              'assets/images/rasi_empty.png',
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            filtered ? 'Tidak ada klaim di sini' : 'Belum ada riwayat klaim',
            textAlign: TextAlign.center,
            style: AppTextStyles.sectionTitle,
          ),
          const SizedBox(height: 6),
          Text(
            filtered
                ? 'Coba pilih filter lain.'
                : 'Semua makanan yang pernah kamu klaim akan tercatat di sini.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(
              fontSize: 15,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
