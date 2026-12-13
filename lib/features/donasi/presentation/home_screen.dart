import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/chunky_button.dart';
import '../../../features/lokasi/data/pickup_point_repository.dart';
import '../../notifikasi/data/notification_repository.dart';
import '../../notifikasi/presentation/notification_screen.dart';
import '../data/food_listing.dart';
import '../data/food_listing_repository.dart';
import '../logic/home_controller.dart';
import 'listing_detail_screen.dart';
import 'listing_form_screen.dart';
import 'widgets/food_listing_card.dart';

/// Beranda — clean layout: large title, one hero card, search + filter,
/// category chips, then the list. One accent colour, lots of air.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => HomeController(
        context.read<FoodListingRepository>(),
        context.read<PickupPointRepository>(),
      ),
      child: const _HomeScreenBody(),
    );
  }
}

class _HomeScreenBody extends StatelessWidget {
  const _HomeScreenBody();

  static const double _gutter = 20;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<HomeController>();
    final unread = context.watch<NotificationRepository>().unreadCount;
    final listings = controller.visibleListings;

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: kIsDonor ? const _DonateButton() : null,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => Future.wait([
            controller.listingRepository.fetchFromApi(),
            context.read<NotificationRepository>().fetchFromApi(silent: true),
          ]),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(_gutter, 12, _gutter, 0),
                sliver: SliverList.list(
                  children: [
                    _Header(
                      unreadCount: unread,
                      onNotifications: () => _openNotifications(context),
                    ),
                    const SizedBox(height: 20),
                    _HeroCard(activePortions: controller.activePortions),
                    const SizedBox(height: 24),
                    _SearchRow(controller: controller),
                  ],
                ),
              ),
              SliverToBoxAdapter(child: _CategoryChips(controller: controller)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(_gutter, 20, _gutter, 0),
                sliver: SliverToBoxAdapter(
                  child: _SectionHeading(count: listings.length),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(_gutter, 12, _gutter, 120),
                sliver: listings.isEmpty
                    ? const SliverToBoxAdapter(child: _EmptyResults())
                    : SliverList.separated(
                        itemCount: listings.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) => _ListingItem(
                          listing: listings[i],
                          controller: controller,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openNotifications(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const NotificationScreen()));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Header
// ─────────────────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header({required this.unreadCount, required this.onNotifications});

  final int unreadCount;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Kampus Utama',
                    style: AppTextStyles.badge.copyWith(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text('Halo, Mahasiswa', style: AppTextStyles.largeTitle),
            ],
          ),
        ),
        _CircleIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notifikasi',
          showDot: unreadCount > 0,
          onTap: onNotifications,
        ),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.showDot = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 22, color: AppColors.textPrimary),
                if (showDot)
                  Positioned(
                    top: 11,
                    right: 12,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.surface,
                          width: 1.5,
                        ),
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

// ─────────────────────────────────────────────────────────────────────────────
// Hero
// ─────────────────────────────────────────────────────────────────────────────

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.activePortions});

  final int activePortions;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 20),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.r24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selamatkan makanan hari ini',
                  style: AppTextStyles.heroTitle,
                ),
                const SizedBox(height: 6),
                Text(
                  'Ambil gratis sebelum terbuang.',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                _PortionPill(count: activePortions),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Image.asset(
            'assets/images/rasi_worried.png',
            width: 92,
            height: 92,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }
}

class _PortionPill extends StatelessWidget {
  const _PortionPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$count porsi tersedia',
            style: AppTextStyles.badge.copyWith(
              fontSize: 12,
              color: AppColors.primaryDeep,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Search + filters
// ─────────────────────────────────────────────────────────────────────────────

class _SearchRow extends StatelessWidget {
  const _SearchRow({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final filterCount = controller.sheetFilterCount;
    return Row(
      children: [
        Expanded(
          child: TextField(
            onChanged: controller.setSearchQuery,
            textInputAction: TextInputAction.search,
            style: AppTextStyles.body,
            decoration: InputDecoration(
              hintText: 'Cari makanan',
              hintStyle: AppTextStyles.body.copyWith(color: AppColors.slate),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.slate,
                size: 22,
              ),
              filled: true,
              fillColor: AppColors.surface,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.r14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.r14),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        _FilterButton(
          count: filterCount,
          onTap: () => _showFilterSheet(context),
        ),
      ],
    );
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.r28),
        ),
      ),
      builder: (_) => _FilterSheet(controller: controller),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = count > 0;
    return Tooltip(
      message: 'Filter',
      child: Material(
        color: active ? AppColors.textPrimary : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.r14),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.tune_rounded,
                  size: 22,
                  color: active ? AppColors.surface : AppColors.textPrimary,
                ),
                if (active)
                  Positioned(
                    top: 7,
                    right: 7,
                    child: Container(
                      width: 16,
                      height: 16,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$count',
                        style: AppTextStyles.badge.copyWith(
                          fontSize: 10,
                          color: AppColors.surface,
                        ),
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

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
        children: [
          _CategoryChip(
            label: 'Semua',
            selected: controller.foodType == null,
            onTap: controller.clearFoodType,
          ),
          for (final type in FoodType.values)
            _CategoryChip(
              label: _foodTypeLabel(type),
              selected: controller.foodType == type,
              onTap: () => controller.toggleFoodType(type),
            ),
          // TODO: remove for final build
          if (kShowDemoControls)
            _CategoryChip(
              label: 'Demo +30m',
              selected: false,
              onTap: controller.fastForwardDemo,
            ),
        ],
      ),
    );
  }
}

/// Duolingo-style chip: outlined with a solid bottom edge; selected = accent.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  static const double _edge = 2;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          height: 38,
          margin: const EdgeInsets.only(bottom: _edge),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            boxShadow: [
              BoxShadow(
                color: selected ? AppColors.primaryDark : AppColors.border,
                blurRadius: 0,
                offset: const Offset(0, _edge),
              ),
            ],
          ),
          child: Text(
            label,
            style: AppTextStyles.chip.copyWith(
              fontSize: 13,
              color: selected ? AppColors.surface : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterSheet extends StatelessWidget {
  const _FilterSheet({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final points = controller.pickupPointRepository.getAll();
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Filter', style: AppTextStyles.sectionTitle),
                    ),
                    if (controller.sheetFilterCount > 0)
                      TextButton(
                        onPressed: controller.resetSheetFilters,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primaryDeep,
                        ),
                        child: Text(
                          'Atur ulang',
                          style: AppTextStyles.chip.copyWith(
                            fontSize: 14,
                            color: AppColors.primaryDeep,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _SheetLabel('Sisa waktu'),
                Wrap(
                  runSpacing: 10,
                  children: [
                    for (final entry in _timeOptions.entries)
                      _CategoryChip(
                        label: entry.value,
                        selected: controller.timeFilter == entry.key,
                        onTap: () => controller.setTimeFilter(entry.key),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                _SheetLabel('Lokasi'),
                Wrap(
                  runSpacing: 10,
                  children: [
                    _CategoryChip(
                      label: 'Semua lokasi',
                      selected: controller.pickupPointId == null,
                      onTap: () => controller.setPickupPoint(null),
                    ),
                    for (final point in points)
                      _CategoryChip(
                        label: point.name,
                        selected: controller.pickupPointId == point.id,
                        onTap: () => controller.setPickupPoint(point.id),
                      ),
                  ],
                ),
                const SizedBox(height: 28),
                ChunkyButton(
                  label: 'Tampilkan hasil',
                  borderRadius: AppRadius.r14,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static const Map<TimeFilter, String> _timeOptions = {
    TimeFilter.semua: 'Semua',
    TimeFilter.kurangDariSatuJam: '< 1 jam',
    TimeFilter.satuSampaiTigaJam: '1-3 jam',
    TimeFilter.lebihDariTigaJam: '> 3 jam',
  };
}

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: AppTextStyles.badge.copyWith(
          fontSize: 13,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// List
// ─────────────────────────────────────────────────────────────────────────────

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text('Tersedia di kampus', style: AppTextStyles.sectionTitle),
        ),
        Text(
          '$count makanan',
          style: AppTextStyles.caption.copyWith(fontSize: 13),
        ),
      ],
    );
  }
}

class _ListingItem extends StatelessWidget {
  const _ListingItem({required this.listing, required this.controller});

  final FoodListing listing;
  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final pickupPoint = controller.pickupPointRepository.getById(
      listing.pickupPointId,
    );
    return FoodListingCard(
      listing: listing,
      pickupPointName: pickupPoint?.name ?? 'Titik pengambilan',
      now: controller.now,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ListingDetailScreen(
            listingId: listing.id,
            showOwnerActions: false,
          ),
        ),
      ),
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
      child: Column(
        children: [
          Image.asset('assets/images/rasi_empty.png', width: 112, height: 112),
          const SizedBox(height: 16),
          Text(
            'Belum ada makanan yang cocok',
            style: AppTextStyles.heading,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Coba kata lain atau ubah filter.',
            style: AppTextStyles.caption.copyWith(fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Donate button
// ─────────────────────────────────────────────────────────────────────────────

class _DonateButton extends StatelessWidget {
  const _DonateButton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 168,
      child: ChunkyButton(
        label: 'Tambah donasi',
        height: 52,
        borderRadius: AppRadius.pill,
        icon: const Icon(Icons.add_rounded, size: 20, color: AppColors.surface),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const ListingFormScreen())),
      ),
    );
  }
}

String _foodTypeLabel(FoodType type) => switch (type) {
  FoodType.makananBerat => 'Makanan berat',
  FoodType.camilan => 'Camilan',
  FoodType.minuman => 'Minuman',
  FoodType.lainnya => 'Lainnya',
};
