import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../donasi/data/food_listing.dart';
import '../../../donasi/presentation/widgets/food_photo.dart';
import '../../../lokasi/data/pickup_point.dart';
import '../../../lokasi/presentation/countdown_screen.dart';
import '../../data/claim.dart';
import '../claim_detail_screen.dart';
import 'claim_status_badge.dart';

/// One claim as a white card: photo, status, name, pickup point, and one
/// status line with the action that fits (pickup time, queue, or cancel).
/// [isHistory] shows the date and the reject/cancel reason instead.
class ClaimCard extends StatelessWidget {
  const ClaimCard({
    super.key,
    required this.claim,
    required this.listing,
    this.pickupPoint,
    this.queuePosition,
    required this.now,
    this.onCancel,
    this.isHistory = false,
  });

  final Claim claim;
  final FoodListing listing;
  final PickupPoint? pickupPoint;
  final int? queuePosition;
  final DateTime now;
  final VoidCallback? onCancel;
  final bool isHistory;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r20),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.r20),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ClaimDetailScreen(claimId: claim.id),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(
                  claim: claim,
                  listing: listing,
                  pickupPointName: pickupPoint?.name,
                  subtitle: isHistory ? _dateText(claim.createdAt, now) : null,
                ),
                ..._footer(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _footer(BuildContext context) {
    final Widget? line = switch (claim.status) {
      ClaimStatus.diterima when !isHistory => _PickupLine(
        deadline: listing.expiresAt,
        now: now,
        onOpen: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CountdownScreen(
              pickupDeadline: listing.expiresAt,
              listingName: listing.name,
              pickupPointName: pickupPoint?.name ?? '',
              pickupPointId: pickupPoint?.id,
              merchantName: listing.donorName,
              orderCode: claim.code,
            ),
          ),
        ),
      ),
      ClaimStatus.menunggu => _InfoLine(
        icon: Icons.hourglass_empty_rounded,
        text: 'Menunggu persetujuan donatur',
        onCancel: onCancel,
      ),
      ClaimStatus.antre => _InfoLine(
        icon: Icons.people_outline_rounded,
        text:
            'Antrean ke-${queuePosition ?? 1} · diajukan otomatis jika ada sisa',
        onCancel: onCancel,
      ),
      ClaimStatus.ditolak when isHistory => _InfoLine(
        icon: Icons.info_outline_rounded,
        text: claim.rejectReason != null
            ? 'Alasan: ${claim.rejectReason}'
            : 'Ditolak oleh donatur',
      ),
      ClaimStatus.dibatalkan when isHistory => _InfoLine(
        icon: Icons.info_outline_rounded,
        text: claim.cancelReason != null
            ? 'Alasan: ${claim.cancelReason}'
            : 'Klaim dibatalkan',
      ),
      _ => null,
    };
    return line == null ? const [] : [const SizedBox(height: 10), line];
  }

  String _dateText(DateTime date, DateTime now) {
    final time = '${_pad(date.hour)}.${_pad(date.minute)}';
    bool sameDay(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;
    if (sameDay(date, now)) return 'Hari ini, $time';
    if (sameDay(date, now.subtract(const Duration(days: 1))))
      return 'Kemarin, $time';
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
    return '${date.day} ${months[date.month - 1]}, $time';
  }

  String _pad(int n) => n.toString().padLeft(2, '0');
}

class _Header extends StatelessWidget {
  const _Header({
    required this.claim,
    required this.listing,
    required this.pickupPointName,
    required this.subtitle,
  });

  final Claim claim;
  final FoodListing listing;
  final String? pickupPointName;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final path = listing.photoPath;
    final details = [
      '${claim.quantity} ${listing.unit}',
      if (pickupPointName != null && pickupPointName!.isNotEmpty)
        pickupPointName!,
    ].join(' · ');

    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.r14),
          child: SizedBox(
            width: 64,
            height: 64,
            child: path != null && path.isNotEmpty
                ? buildFoodPhoto(path)
                : const ColoredBox(
                    color: AppColors.neutralButton,
                    child: Icon(
                      Icons.restaurant_rounded,
                      size: 26,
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
              ClaimStatusBadge(status: claim.status),
              const SizedBox(height: 4),
              Text(
                listing.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              Text(
                subtitle ?? details,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(fontSize: 13),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: AppColors.slate),
      ],
    );
  }
}

/// Accepted claim: deadline + a small chunky button to the countdown.
class _PickupLine extends StatelessWidget {
  const _PickupLine({
    required this.deadline,
    required this.now,
    required this.onOpen,
  });

  final DateTime deadline;
  final DateTime now;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final left = deadline.difference(now);
    final urgent = left <= const Duration(minutes: 10);
    final clock =
        '${deadline.hour.toString().padLeft(2, '0')}.${deadline.minute.toString().padLeft(2, '0')}';
    final leftText = left.isNegative || left == Duration.zero
        ? 'waktu habis'
        : left.inHours > 0
        ? '${left.inHours}j ${left.inMinutes % 60}m lagi'
        : '${left.inMinutes}m lagi';

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: urgent ? AppColors.amberSoft : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.r14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ambil sebelum $clock',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: urgent ? AppColors.amberDark : AppColors.primaryDeep,
                  ),
                ),
                Text(
                  leftText,
                  style: AppTextStyles.caption.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          _SmallChunkyButton(label: 'Lihat waktu', onTap: onOpen),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text, this.onCancel});

  final IconData icon;
  final String text;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        onCancel == null ? 10 : 2,
        4,
        onCancel == null ? 10 : 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.r14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(fontSize: 13),
            ),
          ),
          if (onCancel != null)
            TextButton(
              onPressed: onCancel,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.dangerDark,
              ),
              child: Text(
                'Batalkan',
                style: AppTextStyles.chip.copyWith(
                  fontSize: 13,
                  color: AppColors.dangerDark,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SmallChunkyButton extends StatefulWidget {
  const _SmallChunkyButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_SmallChunkyButton> createState() => _SmallChunkyButtonState();
}

class _SmallChunkyButtonState extends State<_SmallChunkyButton> {
  static const double _edge = 3;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        height: 34,
        margin: const EdgeInsets.only(bottom: _edge),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        transform: Matrix4.translationValues(0, _pressed ? _edge : 0, 0),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.r12),
          boxShadow: _pressed
              ? null
              : const [
                  BoxShadow(
                    color: AppColors.primaryDark,
                    blurRadius: 0,
                    offset: Offset(0, _edge),
                  ),
                ],
        ),
        child: Text(
          widget.label,
          style: AppTextStyles.button.copyWith(
            fontSize: 13,
            color: AppColors.surface,
          ),
        ),
      ),
    );
  }
}
