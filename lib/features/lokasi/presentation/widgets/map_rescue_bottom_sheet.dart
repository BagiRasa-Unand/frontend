import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../donasi/presentation/widgets/food_photo.dart';
import '../../data/map_listing.dart';

/// Draggable sheet listing the donations shown on the map.
class MapRescueBottomSheet extends StatelessWidget {
  const MapRescueBottomSheet({
    super.key,
    required this.listings,
    required this.selectedListingId,
    required this.distanceOf,
    required this.onSelectListing,
    required this.onOpenListing,
  });

  final List<MapListing> listings;
  final String? selectedListingId;

  /// Real distance in meters, or null when the user's position is unknown.
  final double? Function(MapListing listing) distanceOf;
  final ValueChanged<String> onSelectListing;
  final ValueChanged<MapListing> onOpenListing;

  static const double minSize = 0.16;
  static const double midSize = 0.4;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: midSize,
      minChildSize: minSize,
      maxChildSize: 0.8,
      snap: true,
      snapSizes: const [minSize, midSize, 0.8],
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.r28),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.sheetShadow,
                blurRadius: 24,
                offset: Offset(0, -6),
              ),
            ],
          ),
          child: CustomScrollView(
            controller: scrollController,
            slivers: [
              SliverToBoxAdapter(child: _Header(count: listings.length)),
              if (listings.isEmpty)
                const SliverToBoxAdapter(child: _Empty())
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverList.separated(
                    itemCount: listings.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final item = listings[i];
                      return _ListingCard(
                        listing: item,
                        distance: distanceOf(item),
                        selected: item.id == selectedListingId,
                        onTap: () {
                          onSelectListing(item.id);
                          onOpenListing(item);
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 5,
            decoration: BoxDecoration(
              color: AppColors.handle,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  count == 0 ? 'Tidak ada donasi' : '$count donasi tersedia',
                  style: AppTextStyles.sectionTitle,
                ),
              ),
              // Required on every map screen.
              Text(
                '© OpenStreetMap contributors',
                style: AppTextStyles.caption.copyWith(fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({
    required this.listing,
    required this.distance,
    required this.selected,
    required this.onTap,
  });

  final MapListing listing;
  final double? distance;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final urgent = listing.status == MapListingStatus.segeraHabis;
    final details = [
      listing.pickupPointName,
      if (distance != null) _distanceText(distance!),
    ].where((s) => s.isNotEmpty).join(' · ');

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.r20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r20),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.r20),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.surface,
              width: 2,
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.r14),
                child: SizedBox(
                  width: 60,
                  height: 60,
                  child:
                      listing.photoPath != null && listing.photoPath!.isNotEmpty
                      ? buildFoodPhoto(listing.photoPath!)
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
                    if (details.isNotEmpty)
                      Text(
                        details,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(fontSize: 13),
                      ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _Pill(
                          text: 'Sisa ${listing.portionCount} porsi',
                          urgent: urgent,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          's.d. ${_clock(listing.pickupDeadline)}',
                          style: AppTextStyles.caption.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.slate),
            ],
          ),
        ),
      ),
    );
  }

  String _distanceText(double meters) => meters >= 1000
      ? '${(meters / 1000).toStringAsFixed(1)} km'
      : '${meters.round()} m';

  String _clock(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.urgent});

  final String text;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final color = urgent ? AppColors.amberDark : AppColors.primaryDeep;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: urgent ? AppColors.amberSoft : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(text, style: AppTextStyles.badge.copyWith(color: color)),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        children: [
          Image.asset('assets/images/rasi_empty.png', width: 80, height: 80),
          const SizedBox(height: 8),
          Text(
            'Coba kata lain atau ubah filter.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}
