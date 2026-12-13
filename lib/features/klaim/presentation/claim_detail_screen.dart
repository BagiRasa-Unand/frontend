import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/app_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/chunky_button.dart';
import '../../donasi/data/food_listing.dart';
import '../../donasi/data/food_listing_repository.dart';
import '../../donasi/presentation/widgets/food_photo.dart';
import '../../lokasi/data/pickup_point.dart';
import '../../lokasi/data/pickup_point_repository.dart';
import '../../lokasi/presentation/countdown_screen.dart';
import '../../lokasi/presentation/route_screen.dart';
import '../data/claim.dart';
import '../data/claim_repository.dart';
import '../logic/claim_detail_controller.dart';
import 'widgets/claim_decision_sheet.dart';

/// Detail Klaim — status first (mascot + one sentence), then the claim code,
/// the food, and the pickup info. One action at the bottom per status.
class ClaimDetailScreen extends StatelessWidget {
  const ClaimDetailScreen({super.key, required this.claimId});

  final String claimId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => ClaimDetailController(
        claimId: claimId,
        claimRepository: ctx.read<ClaimRepository>(),
        foodRepository: ctx.read<FoodListingRepository>(),
        pickupPointRepository: ctx.read<PickupPointRepository>(),
      ),
      child: const _ClaimDetailBody(),
    );
  }
}

class _ClaimDetailBody extends StatelessWidget {
  const _ClaimDetailBody();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ClaimDetailController>();
    final claim = controller.claim;
    final listing = controller.listing;

    if (claim == null || listing == null) return const _NotFound();

    final status = controller.effectiveStatus;
    final isActive =
        status != ClaimStatus.ditolak && status != ClaimStatus.dibatalkan;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _TopBar(onBack: () => Navigator.of(context).pop()),
            if (kShowDemoControls) _DemoStatusSwitcher(controller: controller),
            const SizedBox(height: 8),
            _StatusHero(
              status: status,
              claim: claim,
              queuePosition: controller.queuePosition,
            ),
            const SizedBox(height: 24),
            if (isActive) ...[
              _ClaimCodeCard(code: controller.claimCode),
              const SizedBox(height: 12),
            ],
            _FoodCard(claim: claim, listing: listing),
            const SizedBox(height: 12),
            _InfoCard(
              claim: claim,
              listing: listing,
              pickupPoint: controller.pickupPoint,
              now: controller.now,
            ),
          ],
        ),
      ),
      bottomNavigationBar: _ActionBar(
        status: status,
        claim: claim,
        listing: listing,
        pickupPoint: controller.pickupPoint,
        claimCode: controller.claimCode,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Top bar
// ─────────────────────────────────────────────────────────────────────────────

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
            'Detail klaim',
            style: AppTextStyles.heading.copyWith(fontSize: 17),
          ),
        ],
      ),
    );
  }
}

/// Demo-only: switch the displayed status (kShowDemoControls).
class _DemoStatusSwitcher extends StatelessWidget {
  const _DemoStatusSwitcher({required this.controller});

  final ClaimDetailController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final status in ClaimStatus.values)
            ChoiceChip(
              label: Text(status.name, style: AppTextStyles.chip),
              selected: controller.effectiveStatus == status,
              onSelected: (_) => controller.setSimulatedStatus(status),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Status hero
// ─────────────────────────────────────────────────────────────────────────────

class _StatusHero extends StatelessWidget {
  const _StatusHero({
    required this.status,
    required this.claim,
    required this.queuePosition,
  });

  final ClaimStatus status;
  final Claim claim;
  final int? queuePosition;

  @override
  Widget build(BuildContext context) {
    final c = _config();
    return Column(
      children: [
        Image.asset(c.mascot, width: 104, height: 104, fit: BoxFit.contain),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: c.pillBackground,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(c.icon, size: 14, color: c.pillText),
              const SizedBox(width: 6),
              Text(
                c.pill,
                style: AppTextStyles.badge.copyWith(
                  fontSize: 12,
                  color: c.pillText,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          c.title,
          textAlign: TextAlign.center,
          style: AppTextStyles.largeTitle.copyWith(
            fontSize: 26,
            height: 32 / 26,
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            c.subtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(
              fontSize: 15,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  _HeroConfig _config() {
    switch (status) {
      case ClaimStatus.menunggu:
        return const _HeroConfig(
          mascot: 'assets/images/rasi_empty.png',
          pill: 'Menunggu persetujuan',
          icon: Icons.hourglass_empty_rounded,
          pillBackground: AppColors.amberSoft,
          pillText: AppColors.amberDark,
          title: 'Sebentar lagi',
          subtitle:
              'Donatur sedang mengecek klaimmu. Klaim batal otomatis '
              'kalau belum disetujui sampai batas ambil.',
        );
      case ClaimStatus.antre:
        final pos = queuePosition ?? 1;
        return _HeroConfig(
          mascot: 'assets/images/rasi_empty.png',
          pill: 'Antrean ke-$pos',
          icon: Icons.people_outline_rounded,
          pillBackground: AppColors.amberSoft,
          pillText: AppColors.amberDark,
          title: 'Kamu dalam antrean',
          subtitle:
              'Klaimmu diajukan otomatis kalau ada porsi yang '
              'tersedia sebelum waktu habis.',
        );
      case ClaimStatus.diterima:
        return const _HeroConfig(
          mascot: 'assets/images/rasi_empty.png',
          pill: 'Diterima',
          icon: Icons.check_circle_rounded,
          pillBackground: AppColors.primarySoft,
          pillText: AppColors.primaryDeep,
          title: 'Siap diambil!',
          subtitle: 'Tunjukkan kode klaim ke petugas sebelum batas waktu.',
        );
      case ClaimStatus.ditolak:
        return _HeroConfig(
          mascot: 'assets/images/rasi_worried.png',
          pill: 'Ditolak',
          icon: Icons.cancel_rounded,
          pillBackground: AppColors.dangerSoft,
          pillText: AppColors.dangerDark,
          title: 'Klaim belum disetujui',
          subtitle: claim.rejectReason != null
              ? 'Alasan: ${claim.rejectReason}'
              : 'Donatur belum bisa memenuhi klaim ini.',
        );
      case ClaimStatus.dibatalkan:
        return _HeroConfig(
          mascot: 'assets/images/rasi_worried.png',
          pill: 'Dibatalkan',
          icon: Icons.do_not_disturb_alt_rounded,
          pillBackground: AppColors.neutralButton,
          pillText: AppColors.textSecondary,
          title: 'Klaim dibatalkan',
          subtitle: claim.cancelReason != null
              ? 'Alasan: ${claim.cancelReason}'
              : 'Klaim ini sudah tidak aktif.',
        );
    }
  }
}

class _HeroConfig {
  const _HeroConfig({
    required this.mascot,
    required this.pill,
    required this.icon,
    required this.pillBackground,
    required this.pillText,
    required this.title,
    required this.subtitle,
  });

  final String mascot;
  final String pill;
  final IconData icon;
  final Color pillBackground;
  final Color pillText;
  final String title;
  final String subtitle;
}

// ─────────────────────────────────────────────────────────────────────────────
// Cards
// ─────────────────────────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r20),
      ),
      child: child,
    );
  }
}

class _ClaimCodeCard extends StatelessWidget {
  const _ClaimCodeCard({required this.code});

  /// Null while the claim has not been synced to the server yet.
  final String? code;

  @override
  Widget build(BuildContext context) {
    final code = this.code;
    if (code == null) {
      return _Card(
        child: Row(
          children: [
            const Icon(
              Icons.hourglass_empty_rounded,
              size: 20,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Kode klaim muncul setelah klaimmu tersimpan di server.',
                style: AppTextStyles.caption.copyWith(
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return _Card(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kode klaim',
                  style: AppTextStyles.caption.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  code,
                  style: AppTextStyles.largeTitle.copyWith(
                    fontSize: 28,
                    letterSpacing: 1.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Tooltip(
            message: 'Salin kode',
            child: Material(
              color: AppColors.neutralButton,
              borderRadius: BorderRadius.circular(AppRadius.r12),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.r12),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: code));
                  AppSnackBar.show(
                    context,
                    AppSnackBar.create(
                      content: const Text('Kode klaim disalin'),
                    ),
                  );
                },
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.copy_rounded,
                    size: 20,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FoodCard extends StatelessWidget {
  const _FoodCard({required this.claim, required this.listing});

  final Claim claim;
  final FoodListing listing;

  @override
  Widget build(BuildContext context) {
    final path = listing.photoPath;
    return _Card(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.r12),
            child: SizedBox(
              width: 60,
              height: 60,
              child: path != null && path.isNotEmpty
                  ? buildFoodPhoto(path, fit: BoxFit.cover)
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
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${claim.quantity} ${listing.unit} diklaim',
                  style: AppTextStyles.caption.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Grouped rows (iOS style) + pickup map.
class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.claim,
    required this.listing,
    required this.pickupPoint,
    required this.now,
  });

  final Claim claim;
  final FoodListing listing;
  final PickupPoint? pickupPoint;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final point = pickupPoint;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _InfoRow(label: 'Diajukan', value: _dateTime(claim.createdAt, now)),
          const _RowDivider(),
          _InfoRow(
            label: 'Batas ambil',
            value: _dateTime(listing.expiresAt, now),
            trailing: _timeLeftText(listing.timeLeftAt(now)),
          ),
          const _RowDivider(),
          Text(
            'Titik pengambilan',
            style: AppTextStyles.caption.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 4),
          if (point == null)
            Text('Titik pengambilan tidak tersedia.', style: AppTextStyles.body)
          else ...[
            Text(
              point.name,
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              point.address,
              style: AppTextStyles.caption.copyWith(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 12),
            _MiniMap(point: point),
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
        ],
      ),
    );
  }

  String? _timeLeftText(Duration d) {
    if (d == Duration.zero) return 'waktu habis';
    if (d.inHours > 0) return '${d.inHours}j ${d.inMinutes % 60}m lagi';
    return '${d.inMinutes}m lagi';
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.trailing});

  final String label;
  final String value;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.caption.copyWith(fontSize: 13),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              value,
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: AppTextStyles.caption.copyWith(fontSize: 12),
              ),
          ],
        ),
      ],
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 14),
      child: Divider(height: 1, thickness: 1, color: AppColors.border),
    );
  }
}

class _MiniMap extends StatelessWidget {
  const _MiniMap({required this.point});

  final PickupPoint point;

  @override
  Widget build(BuildContext context) {
    final location = LatLng(point.latitude, point.longitude);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.r14),
      child: SizedBox(
        height: 130,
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
                  width: 34,
                  height: 34,
                  child: const Icon(
                    Icons.location_on_rounded,
                    color: AppColors.primary,
                    size: 34,
                  ),
                ),
              ],
            ),
            Align(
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
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 9,
                    height: 1.3,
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
// Bottom action
// ─────────────────────────────────────────────────────────────────────────────

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.status,
    required this.claim,
    required this.listing,
    required this.pickupPoint,
    required this.claimCode,
  });

  final ClaimStatus status;
  final Claim claim;
  final FoodListing listing;
  final PickupPoint? pickupPoint;
  final String? claimCode;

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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: _button(context),
        ),
      ),
    );
  }

  Widget _button(BuildContext context) {
    switch (status) {
      case ClaimStatus.diterima:
        return ChunkyButton(
          label: 'Lihat waktu pengambilan',
          height: 54,
          borderRadius: AppRadius.r14,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CountdownScreen(
                pickupDeadline: listing.expiresAt,
                listingName: listing.name,
                pickupPointName: pickupPoint?.name ?? '',
                pickupPointId: pickupPoint?.id,
                merchantName: listing.donorName,
                orderCode: claimCode,
              ),
            ),
          ),
        );
      case ClaimStatus.menunggu:
      case ClaimStatus.antre:
        return ChunkyButton(
          label: 'Batalkan klaim',
          height: 54,
          borderRadius: AppRadius.r14,
          fillColor: AppColors.dangerSoft,
          shadowColor: AppColors.dangerSoftShadow,
          textColor: AppColors.dangerDark,
          onTap: () =>
              showClaimDecisionSheet(context, claim, ClaimDecision.cancel),
        );
      case ClaimStatus.ditolak:
      case ClaimStatus.dibatalkan:
        return ChunkyButton(
          label: 'Cari makanan lain',
          height: 54,
          borderRadius: AppRadius.r14,
          onTap: () => Navigator.of(context).popUntil((route) => route.isFirst),
        );
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Not found
// ─────────────────────────────────────────────────────────────────────────────

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            children: [
              _TopBar(onBack: () => Navigator.of(context).pop()),
              const Spacer(),
              Image.asset(
                'assets/images/rasi_empty.png',
                width: 112,
                height: 112,
              ),
              const SizedBox(height: 16),
              Text(
                'Klaim tidak ditemukan',
                style: AppTextStyles.sectionTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Klaim atau makanannya sudah dihapus.',
                style: AppTextStyles.caption.copyWith(fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              ChunkyButton(
                label: 'Kembali',
                height: 54,
                borderRadius: AppRadius.r14,
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

String _dateTime(DateTime value, DateTime now) {
  final time =
      '${value.hour.toString().padLeft(2, '0')}.${value.minute.toString().padLeft(2, '0')}';
  final sameDay =
      value.year == now.year &&
      value.month == now.month &&
      value.day == now.day;
  return sameDay ? 'Hari ini, $time' : '${value.day}/${value.month}, $time';
}
