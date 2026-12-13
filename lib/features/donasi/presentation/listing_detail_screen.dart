import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/app_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/chunky_button.dart';
import '../../klaim/presentation/claim_form_sheet.dart';
import '../../lokasi/data/pickup_point.dart';
import '../../lokasi/data/pickup_point_repository.dart';
import '../../lokasi/presentation/route_screen.dart';
import '../data/food_listing.dart';
import '../data/food_listing_repository.dart';
import '../logic/listing_detail_controller.dart';
import 'delete_listing_sheet.dart';
import 'listing_form_screen.dart';
import 'widgets/food_photo.dart';
import 'widgets/status_badge.dart';

/// Detail Makanan — full-bleed photo, a white sheet with the essentials, and
/// one clear action at the bottom. Only real data is shown.
class ListingDetailScreen extends StatelessWidget {
  const ListingDetailScreen({
    super.key,
    required this.listingId,
    this.showOwnerActions = true,
  });

  final String listingId;
  final bool showOwnerActions;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ListingDetailController(
        listingId: listingId,
        listingRepository: context.read<FoodListingRepository>(),
        pickupPointRepository: context.read<PickupPointRepository>(),
      ),
      child: _ListingDetailBody(showOwnerActions: showOwnerActions),
    );
  }
}

class _ListingDetailBody extends StatelessWidget {
  const _ListingDetailBody({required this.showOwnerActions});

  final bool showOwnerActions;

  static const double _photoHeight = 320;
  static const double _sheetOverlap = 28;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ListingDetailController>();
    final listing = controller.listing;
    if (listing == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.of(context).maybePop();
      });
      return const Scaffold(backgroundColor: AppColors.surface);
    }

    final now = controller.now;
    final status = listing.statusAt(now);
    final isOwner = showOwnerActions && listing.donorId == kCurrentUserId;
    final isExpired = status == ListingStatus.kadaluarsa;
    final isQueueOnly = status == ListingStatus.habisDiklaim;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // Photo and sheet share one box so the sheet's rounded top can
              // overlap the photo (separate slivers would clip it).
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    SizedBox(
                      height: _photoHeight,
                      child: _Photo(path: listing.photoPath),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -_sheetOverlap),
                      child: Container(
                        decoration: const BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(AppRadius.r28),
                          ),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _TitleBlock(
                              listing: listing,
                              status: status,
                              now: now,
                            ),
                            const SizedBox(height: 20),
                            _StockCard(
                              listing: listing,
                              status: status,
                              now: now,
                            ),
                            const _SectionDivider(),
                            _PickupSection(point: controller.pickupPoint),
                            const _SectionDivider(),
                            _DescriptionSection(
                              description: listing.description,
                            ),
                            const SizedBox(height: 20),
                            const _PickupNote(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          _TopButtons(
            onBack: () => Navigator.of(context).pop(),
            onShare: () => _showShareStub(context),
          ),
        ],
      ),
      bottomNavigationBar: _ActionBar(
        isOwner: isOwner,
        isExpired: isExpired,
        isQueueOnly: isQueueOnly,
        onEdit: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ListingFormScreen(listing: listing),
          ),
        ),
        onDelete: () => showDeleteListingSheet(context, listing),
        onClaim: () => showClaimSheet(context, listing),
      ),
    );
  }

  // TODO(stub): share listing via the platform share sheet.
  void _showShareStub(BuildContext context) {
    AppSnackBar.show(
      context,
      AppSnackBar.create(
        content: const Text('Fitur ini belum tersedia'),
        tone: AppSnackBarTone.info,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Photo + floating buttons
// ─────────────────────────────────────────────────────────────────────────────

class _Photo extends StatelessWidget {
  const _Photo({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    if (path != null) return buildFoodPhoto(path!);
    return const ColoredBox(
      color: AppColors.neutralButton,
      child: Center(
        child: Icon(Icons.restaurant_rounded, size: 64, color: AppColors.slate),
      ),
    );
  }
}

class _TopButtons extends StatelessWidget {
  const _TopButtons({required this.onBack, required this.onShare});

  final VoidCallback onBack;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Positioned(
      top: top + 8,
      left: 16,
      right: 16,
      child: Row(
        children: [
          _RoundButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Kembali',
            onTap: onBack,
          ),
          const Spacer(),
          _RoundButton(
            icon: Icons.ios_share_rounded,
            tooltip: 'Bagikan',
            onTap: onShare,
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 22, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Title, donor, stock
// ─────────────────────────────────────────────────────────────────────────────

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({
    required this.listing,
    required this.status,
    required this.now,
  });

  final FoodListing listing;
  final ListingStatus status;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            StatusBadge(status: status),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '${_foodTypeLabel(listing.foodType)} · ${_uploadedText(listing.createdAt, now)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          listing.name,
          style: AppTextStyles.largeTitle.copyWith(
            fontSize: 26,
            height: 32 / 26,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.storefront_rounded,
                size: 18,
                color: AppColors.primaryDeep,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    listing.donorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardTitle,
                  ),
                  Text('Donatur', style: AppTextStyles.caption),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _uploadedText(DateTime createdAt, DateTime now) {
    final diff = now.difference(createdAt);
    if (diff.isNegative || diff.inMinutes < 1) return 'baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }
}

/// Neutral tile with three facts and a Duolingo-style progress bar.
class _StockCard extends StatelessWidget {
  const _StockCard({
    required this.listing,
    required this.status,
    required this.now,
  });

  final FoodListing listing;
  final ListingStatus status;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final urgent = status == ListingStatus.segeraHabis;
    final progress = listing.quantityTotal == 0
        ? 0.0
        : (listing.quantityRemaining / listing.quantityTotal).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.r20),
      ),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                _Fact(
                  label: 'Sisa',
                  value:
                      '${listing.quantityRemaining}/${listing.quantityTotal}',
                  unit: listing.unit,
                ),
                const _FactDivider(),
                _Fact(
                  label: 'Waktu',
                  value: _timeLeftText(listing.timeLeftAt(now)),
                  valueColor: urgent ? AppColors.amberDark : null,
                ),
                const _FactDivider(),
                _Fact(
                  label: 'Batas ambil',
                  value: _clock(listing.expiresAt),
                  unit: _dayText(listing.expiresAt, now),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _ProgressBar(
            value: progress.toDouble(),
            color: urgent ? AppColors.amber : AppColors.primary,
          ),
        ],
      ),
    );
  }

  String _timeLeftText(Duration d) {
    if (d == Duration.zero) return 'Habis';
    if (d.inHours > 0) return '${d.inHours}j ${d.inMinutes % 60}m';
    return '${d.inMinutes}m';
  }

  String _dayText(DateTime value, DateTime now) {
    final sameDay =
        value.year == now.year &&
        value.month == now.month &&
        value.day == now.day;
    if (sameDay) return 'hari ini';
    return '${value.day}/${value.month}';
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.label,
    required this.value,
    this.unit,
    this.valueColor,
  });

  final String label;
  final String value;
  final String? unit;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: AppTextStyles.caption),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            style: AppTextStyles.sectionTitle.copyWith(
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
          if (unit != null) Text(unit!, style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

class _FactDivider extends StatelessWidget {
  const _FactDivider();

  @override
  Widget build(BuildContext context) {
    return const VerticalDivider(
      width: 1,
      thickness: 1,
      color: AppColors.border,
      indent: 4,
      endIndent: 4,
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: SizedBox(
        height: 12,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.border),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                // Duolingo-style highlight strip on top of the fill.
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    height: 3,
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

// ─────────────────────────────────────────────────────────────────────────────
// Pickup point
// ─────────────────────────────────────────────────────────────────────────────

class _PickupSection extends StatelessWidget {
  const _PickupSection({required this.point});

  final PickupPoint? point;

  @override
  Widget build(BuildContext context) {
    final point = this.point;
    if (point == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Titik pengambilan', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 8),
          Text('Titik pengambilan tidak tersedia.', style: AppTextStyles.body),
        ],
      );
    }

    final location = LatLng(point.latitude, point.longitude);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Titik pengambilan', style: AppTextStyles.sectionTitle),
        const SizedBox(height: 12),
        Text(point.name, style: AppTextStyles.cardTitle.copyWith(fontSize: 16)),
        const SizedBox(height: 2),
        Text(
          point.address,
          style: AppTextStyles.body.copyWith(
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(
              Icons.schedule_rounded,
              size: 15,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              _hoursText(point),
              style: AppTextStyles.caption.copyWith(fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.r16),
          child: SizedBox(
            height: 150,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: location,
                initialZoom: 16,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.bagirasa.unand',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: location,
                      width: 36,
                      height: 36,
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: AppColors.primary,
                        size: 36,
                      ),
                    ),
                  ],
                ),
                const _MapAttribution(),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ChunkyButton(
          label: 'Lihat rute',
          variant: ChunkyButtonVariant.neutral,
          height: 46,
          edge: 3,
          borderRadius: AppRadius.r14,
          icon: const Icon(
            Icons.directions_walk_rounded,
            size: 18,
            color: AppColors.textPrimary,
          ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => RouteScreen(pickupPointId: point.id),
            ),
          ),
        ),
      ],
    );
  }

  String _hoursText(PickupPoint point) {
    final hours =
        '${point.openTime.replaceAll(':', '.')}–'
        '${point.closeTime.replaceAll(':', '.')}';
    return switch (point.status) {
      PickupPointStatus.aktif => 'Buka $hours',
      PickupPointStatus.tutup => 'Tutup · jam buka $hours',
      PickupPointStatus.nonAktif => 'Tidak aktif',
    };
  }
}

class _MapAttribution extends StatelessWidget {
  const _MapAttribution();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomRight,
      child: Container(
        margin: const EdgeInsets.all(6),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(AppRadius.r4),
        ),
        child: Text(
          '© OpenStreetMap contributors',
          style: AppTextStyles.caption.copyWith(fontSize: 9, height: 1.3),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Description + note
// ─────────────────────────────────────────────────────────────────────────────

class _DescriptionSection extends StatelessWidget {
  const _DescriptionSection({required this.description});

  final String description;

  @override
  Widget build(BuildContext context) {
    final text = description.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Deskripsi', style: AppTextStyles.sectionTitle),
        const SizedBox(height: 8),
        Text(
          text.isEmpty ? 'Donatur tidak menambahkan deskripsi.' : text,
          style: AppTextStyles.body.copyWith(
            fontSize: 15,
            height: 1.5,
            color: text.isEmpty
                ? AppColors.textSecondary
                : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _PickupNote extends StatelessWidget {
  const _PickupNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.r16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Tunjukkan kode klaim ke petugas saat mengambil. '
              'Bawa wadah sendiri kalau bisa.',
              style: AppTextStyles.caption.copyWith(fontSize: 13, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Divider(height: 1, thickness: 1, color: AppColors.border),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom action bar
// ─────────────────────────────────────────────────────────────────────────────

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.isOwner,
    required this.isExpired,
    required this.isQueueOnly,
    required this.onEdit,
    required this.onDelete,
    required this.onClaim,
  });

  final bool isOwner;
  final bool isExpired;
  final bool isQueueOnly;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
          child: isOwner
              ? _ownerActions()
              : kIsDonor
              ? _donorNote()
              : _claimAction(),
        ),
      ),
    );
  }

  Widget _ownerActions() {
    return Row(
      children: [
        Expanded(
          child: ChunkyButton(
            label: 'Hapus',
            onTap: onDelete,
            height: 52,
            borderRadius: AppRadius.r14,
            fillColor: AppColors.dangerSoft,
            shadowColor: AppColors.dangerSoftShadow,
            textColor: AppColors.dangerDark,
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 18,
              color: AppColors.dangerDark,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ChunkyButton(
            label: 'Ubah',
            onTap: onEdit,
            height: 52,
            borderRadius: AppRadius.r14,
            icon: const Icon(
              Icons.edit_rounded,
              size: 18,
              color: AppColors.surface,
            ),
          ),
        ),
      ],
    );
  }

  /// Donors cannot claim. Point two-role accounts to Pindah akun.
  Widget _donorNote() {
    final canSwitch = AppSession.instance.roles.contains('PENERIMA');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: AppColors.slate,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              canSwitch
                  ? 'Kamu sedang memakai akun Donatur. Pindah ke akun Mahasiswa di Profil untuk mengklaim.'
                  : 'Akun Donatur tidak bisa mengklaim makanan.',
              style: AppTextStyles.caption.copyWith(fontSize: 14, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _claimAction() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ChunkyButton(
          label: isExpired
              ? 'Tidak bisa diklaim'
              : isQueueOnly
              ? 'Masuk antrean'
              : 'Klaim makanan',
          onTap: isExpired ? null : onClaim,
          height: 54,
          borderRadius: AppRadius.r14,
          fillColor: isQueueOnly && !isExpired ? AppColors.amberSoft : null,
          shadowColor: isQueueOnly && !isExpired ? AppColors.amberBorder : null,
          textColor: isQueueOnly && !isExpired ? AppColors.amberDark : null,
        ),
        const SizedBox(height: 4),
        Text(
          isExpired
              ? 'Waktu pengambilan makanan ini sudah habis.'
              : isQueueOnly
              ? 'Stok sedang penuh · masuk daftar antrean FIFO'
              : 'Gratis · maks. 2 porsi per klaim',
          style: AppTextStyles.caption,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

String _clock(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}.${value.minute.toString().padLeft(2, '0')}';

String _foodTypeLabel(FoodType type) => switch (type) {
  FoodType.makananBerat => 'Makanan berat',
  FoodType.camilan => 'Camilan',
  FoodType.minuman => 'Minuman',
  FoodType.lainnya => 'Lainnya',
};
