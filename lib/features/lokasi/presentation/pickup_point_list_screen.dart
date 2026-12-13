import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/chunky_button.dart';
import '../data/pickup_point.dart';
import '../logic/pickup_point_list_notifier.dart';
import 'delete_pickup_point_sheet.dart';
import 'pickup_point_form_screen.dart';

/// Kelola Titik Pengambilan — two stat tiles, then one card per point with an
/// open/closed switch and Ubah / Hapus actions. One add button at the bottom.
class PickupPointListScreen extends StatelessWidget {
  const PickupPointListScreen({super.key});

  static void _openForm(BuildContext context, {PickupPoint? point}) {
    final notifier = context.read<PickupPointListNotifier>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: notifier,
          child: PickupPointFormScreen(point: point),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<PickupPointListNotifier>();
    final points = notifier.points;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _TopBar(onBack: () => Navigator.of(context).pop()),
            const SizedBox(height: 20),
            if (points.isEmpty)
              const _EmptyState()
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      value: '${notifier.activePoints}',
                      label: 'buka dari ${notifier.totalPoints} titik',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatTile(
                      value: '${notifier.totalActiveListings}',
                      label: 'donasi aktif',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              for (final point in points) ...[
                _PointCard(
                  point: point,
                  onEdit: () => _openForm(context, point: point),
                  onDelete: () => showDeletePickupPointSheet(context, point),
                  onToggle: () => notifier.toggleStatus(point.id),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: ChunkyButton(
              label: 'Tambah titik',
              height: 54,
              borderRadius: AppRadius.r14,
              icon: const Icon(
                Icons.add_rounded,
                size: 22,
                color: AppColors.surface,
              ),
              onTap: () => _openForm(context),
            ),
          ),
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
            'Titik pengambilan',
            style: AppTextStyles.heading.copyWith(fontSize: 17),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: AppTextStyles.largeTitle.copyWith(fontSize: 30, height: 1.1),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTextStyles.caption.copyWith(fontSize: 13)),
        ],
      ),
    );
  }
}

class _PointCard extends StatelessWidget {
  const _PointCard({
    required this.point,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  final PickupPoint point;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final isOpen = point.status == PickupPointStatus.aktif;
    final (statusLabel, statusColor) = switch (point.status) {
      PickupPointStatus.aktif => ('Buka', AppColors.primaryDeep),
      PickupPointStatus.tutup => ('Tutup', AppColors.textSecondary),
      PickupPointStatus.nonAktif => ('Tidak aktif', AppColors.textSecondary),
    };
    final hours =
        '${point.openTime.replaceAll(':', '.')}–${point.closeTime.replaceAll(':', '.')}';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r20),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onEdit,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.r20),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isOpen
                          ? AppColors.primarySoft
                          : AppColors.neutralButton,
                      borderRadius: BorderRadius.circular(AppRadius.r12),
                    ),
                    child: Icon(
                      Icons.storefront_rounded,
                      size: 22,
                      color: isOpen ? AppColors.primaryDeep : AppColors.slate,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          point.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardTitle.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          point.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: statusLabel,
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              TextSpan(
                                text:
                                    ' · $hours · ${point.activeListingCount} donasi',
                              ),
                            ],
                          ),
                          style: AppTextStyles.caption.copyWith(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: isOpen,
                    onChanged: (_) => onToggle(),
                    activeTrackColor: AppColors.primary,
                    inactiveTrackColor: AppColors.toggleInactive,
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          IntrinsicHeight(
            child: Row(
              children: [
                _CardAction(
                  icon: Icons.edit_rounded,
                  label: 'Ubah',
                  color: AppColors.textPrimary,
                  onTap: onEdit,
                  radius: const BorderRadius.only(
                    bottomLeft: Radius.circular(AppRadius.r20),
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
                _CardAction(
                  icon: Icons.delete_outline_rounded,
                  label: 'Hapus',
                  color: AppColors.dangerDark,
                  onTap: onDelete,
                  radius: const BorderRadius.only(
                    bottomRight: Radius.circular(AppRadius.r20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    required this.radius,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: SizedBox(
          height: 46,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTextStyles.chip.copyWith(fontSize: 14, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: [
          Container(
            width: 160,
            height: 160,
            padding: const EdgeInsets.all(22),
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              'assets/images/rasi_empty.png',
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Belum ada titik pengambilan',
            textAlign: TextAlign.center,
            style: AppTextStyles.sectionTitle,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Tambahkan titik pertama supaya mahasiswa tahu di mana '
              'mengambil donasimu.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                fontSize: 15,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
