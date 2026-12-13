import 'package:flutter/material.dart';

import '../../../../core/app_session.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/food_listing.dart';
import 'food_photo.dart';

/// Clean list card for one food listing on Beranda.
///
/// Flat white surface on the grey page, one photo, two lines of text, one
/// meta row. The whole card is the tap target; the small chunky "Klaim" pill
/// is the only coloured element, so the list stays quiet.
class FoodListingCard extends StatelessWidget {
  const FoodListingCard({
    super.key,
    required this.listing,
    required this.pickupPointName,
    required this.now,
    required this.onTap,
  });

  final FoodListing listing;
  final String pickupPointName;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = listing.statusAt(now);
    final isExpired = status == ListingStatus.kadaluarsa;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.r20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r20),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Opacity(
            opacity: isExpired ? 0.55 : 1,
            child: Row(
              children: [
                _ListingPhoto(path: listing.photoPath),
                const SizedBox(width: 14),
                Expanded(
                  child: _ListingDetails(
                    listing: listing,
                    pickupPointName: pickupPointName,
                    status: status,
                    isExpired: isExpired,
                    now: now,
                    onTap: onTap,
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

class _ListingPhoto extends StatelessWidget {
  const _ListingPhoto({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.r14),
      child: SizedBox(
        width: 92,
        height: 92,
        child: path == null
            ? const ColoredBox(
                color: AppColors.neutralButton,
                child: Icon(
                  Icons.restaurant_rounded,
                  size: 32,
                  color: AppColors.slate,
                ),
              )
            : buildFoodPhoto(path!),
      ),
    );
  }
}

class _ListingDetails extends StatelessWidget {
  const _ListingDetails({
    required this.listing,
    required this.pickupPointName,
    required this.status,
    required this.isExpired,
    required this.now,
    required this.onTap,
  });

  final FoodListing listing;
  final String pickupPointName;
  final ListingStatus status;
  final bool isExpired;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isQueueOnly = status == ListingStatus.habisDiklaim && !kIsDonor;
    return SizedBox(
      height: 92,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            listing.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: 16,
              height: 22 / 16,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${_quantityText()} · $pickupPointName',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: _TimePill(status: status, text: _timeText()),
              ),
              const SizedBox(width: 8),
              _ClaimPill(
                label: _actionLabel(),
                enabled: !isExpired,
                isQueue: isQueueOnly,
                onTap: onTap,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _quantityText() {
    if (status == ListingStatus.habisDiklaim) return 'Stok penuh';
    return 'Sisa ${listing.quantityRemaining} ${listing.unit}';
  }

  String _actionLabel() => switch (status) {
    ListingStatus.habisDiklaim => kIsDonor ? 'Lihat' : 'Antre',
    ListingStatus.kadaluarsa => 'Usai',
    // Donors cannot claim; they can only look.
    _ => kIsDonor ? 'Lihat' : 'Klaim',
  };

  String _timeText() {
    if (status == ListingStatus.kadaluarsa) return 'Waktu habis';
    final duration = listing.timeLeftAt(now);
    if (duration == Duration.zero) return 'Waktu habis';
    if (duration.inHours > 0) {
      return '${duration.inHours}j ${duration.inMinutes % 60}m lagi';
    }
    return '${duration.inMinutes}m lagi';
  }
}

/// Time-left pill. Neutral by default; amber only when the listing is urgent.
class _TimePill extends StatelessWidget {
  const _TimePill({required this.status, required this.text});

  final ListingStatus status;
  final String text;

  @override
  Widget build(BuildContext context) {
    final urgent = status == ListingStatus.segeraHabis;
    final color = urgent ? AppColors.amberDark : AppColors.textSecondary;

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: urgent ? AppColors.amberSoft : AppColors.neutralButton,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              urgent
                  ? Icons.local_fire_department_rounded
                  : Icons.schedule_rounded,
              size: 13,
              color: color,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.badge.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small Duolingo-style pill with a solid bottom edge that presses down.
class _ClaimPill extends StatefulWidget {
  const _ClaimPill({
    required this.label,
    required this.enabled,
    this.isQueue = false,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final bool isQueue;
  final VoidCallback onTap;

  @override
  State<_ClaimPill> createState() => _ClaimPillState();
}

class _ClaimPillState extends State<_ClaimPill> {
  static const double _edge = 3;
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.enabled) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    final fillColor = !enabled
        ? AppColors.neutralButton
        : widget.isQueue
        ? AppColors.amberSoft
        : AppColors.primary;
    final shadowColor = widget.isQueue
        ? AppColors.amberBorder
        : AppColors.primaryDark;
    final textColor = !enabled
        ? AppColors.slate
        : widget.isQueue
        ? AppColors.amberDark
        : AppColors.surface;

    return GestureDetector(
      onTap: enabled ? widget.onTap : null,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        curve: Curves.easeOut,
        margin: const EdgeInsets.only(bottom: _edge),
        transform: Matrix4.translationValues(0, _pressed ? _edge : 0, 0),
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(AppRadius.r12),
          boxShadow: enabled && !_pressed
              ? [
                  BoxShadow(
                    color: shadowColor,
                    blurRadius: 0,
                    offset: const Offset(0, _edge),
                  ),
                ]
              : null,
        ),
        child: Text(
          widget.label,
          style: AppTextStyles.button.copyWith(fontSize: 13, color: textColor),
        ),
      ),
    );
  }
}
