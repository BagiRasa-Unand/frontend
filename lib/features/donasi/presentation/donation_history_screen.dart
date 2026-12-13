import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../lokasi/data/pickup_point_repository.dart';
import '../data/food_listing.dart';
import '../data/food_listing_repository.dart';
import '../logic/donation_history_controller.dart';
import 'listing_detail_screen.dart';
import 'widgets/food_photo.dart';
import 'widgets/status_badge.dart';

/// Riwayat donasi — three real numbers, status filters, and every listing
/// this donor has published with how much of it was shared.
class DonationHistoryScreen extends StatelessWidget {
  const DonationHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          DonationHistoryController(context.read<FoodListingRepository>()),
      child: const _DonationHistoryBody(),
    );
  }
}

class _DonationHistoryBody extends StatelessWidget {
  const _DonationHistoryBody();

  static const Map<DonationHistoryFilter, String> _filterLabels = {
    DonationHistoryFilter.semua: 'Semua',
    DonationHistoryFilter.tersedia: 'Tersedia',
    DonationHistoryFilter.habisDiklaim: 'Habis diklaim',
    DonationHistoryFilter.kadaluarsa: 'Kedaluwarsa',
  };

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DonationHistoryController>();
    final stats = controller.stats;
    final listings = controller.listings;
    final pickupPoints = context.read<PickupPointRepository>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: FormTopBar(
                title: '',
                onBack: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  Text('Riwayat donasi', style: AppTextStyles.largeTitle),
                  const SizedBox(height: 20),
                  _StatsCard(stats: stats),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      children: [
                        for (final entry in _filterLabels.entries)
                          _FilterChip(
                            label: entry.value,
                            count: controller.countFor(entry.key),
                            selected: controller.filter == entry.key,
                            onTap: () => controller.setFilter(entry.key),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (listings.isEmpty)
                    _EmptyHistory(
                      filtered:
                          controller.filter != DonationHistoryFilter.semua,
                    )
                  else
                    for (final listing in listings)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _HistoryCard(
                          listing: listing,
                          now: controller.now,
                          pickupPointName: pickupPoints
                              .getById(listing.pickupPointId)
                              ?.name,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ListingDetailScreen(listingId: listing.id),
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats});

  final DonorStats stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r20),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _Stat(value: stats.totalSaved, label: 'porsi dibagikan'),
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: AppColors.border,
            ),
            _Stat(value: stats.totalListings, label: 'donasi'),
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: AppColors.border,
            ),
            _Stat(value: stats.expiredCount, label: 'kedaluwarsa'),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: AppTextStyles.largeTitle.copyWith(fontSize: 26, height: 1.1),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTextStyles.caption.copyWith(fontSize: 13)),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.textPrimary : AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: label),
                  TextSpan(
                    text: '  $count',
                    style: TextStyle(
                      color: selected ? AppColors.handle : AppColors.slate,
                    ),
                  ),
                ],
              ),
              style: AppTextStyles.chip.copyWith(fontSize: 13, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.listing,
    required this.now,
    required this.pickupPointName,
    required this.onTap,
  });

  final FoodListing listing;
  final DateTime now;
  final String? pickupPointName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = listing.statusAt(now);
    final expired = status == ListingStatus.kadaluarsa;
    final shared = listing.claimedQuantity;
    final total = listing.quantityTotal;
    final progress = total == 0
        ? 0.0
        : (shared / total).clamp(0.0, 1.0).toDouble();
    // Date first: long pickup point names would otherwise hide it.
    final subtitle = [
      _dateText(listing.createdAt),
      if (pickupPointName != null && pickupPointName!.isNotEmpty)
        pickupPointName!,
    ].join(' · ');

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.r20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r20),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.r14),
                    child: SizedBox(
                      width: 60,
                      height: 60,
                      child:
                          listing.photoPath != null &&
                              listing.photoPath!.isNotEmpty
                          ? Opacity(
                              opacity: expired ? 0.6 : 1,
                              child: buildFoodPhoto(listing.photoPath!),
                            )
                          : const ColoredBox(
                              color: AppColors.neutralButton,
                              child: Icon(
                                Icons.restaurant_rounded,
                                size: 24,
                                color: AppColors.slate,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          listing.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardTitle.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(fontSize: 13),
                        ),
                        const SizedBox(height: 6),
                        StatusBadge(status: status, compact: true),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.slate,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$shared dari $total porsi dibagikan',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (expired && listing.quantityRemaining > 0)
                    Text(
                      '${listing.quantityRemaining} tidak terambil',
                      style: AppTextStyles.caption.copyWith(fontSize: 13),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: AppColors.neutralButton,
                  color: expired ? AppColors.slate : AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _dateText(DateTime date) {
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final diff = today.difference(day).inDays;
    final time =
        '${date.hour.toString().padLeft(2, '0')}.${date.minute.toString().padLeft(2, '0')}';
    if (diff == 0) return 'Hari ini, $time';
    if (diff == 1) return 'Kemarin, $time';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({required this.filtered});

  final bool filtered;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
      child: Column(
        children: [
          Image.asset('assets/images/rasi_empty.png', width: 112, height: 112),
          const SizedBox(height: 16),
          Text(
            filtered ? 'Tidak ada di kategori ini' : 'Belum ada donasi',
            style: AppTextStyles.sectionTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            filtered
                ? 'Coba kategori lain.'
                : 'Donasi yang kamu buat akan tercatat di sini.',
            style: AppTextStyles.caption.copyWith(fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
