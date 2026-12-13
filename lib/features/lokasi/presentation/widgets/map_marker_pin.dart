import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/map_listing.dart';

/// Map pin: a round badge with the portions left (green, amber when almost
/// gone) and a small tail. The point's name shows only when selected.
class MapMarkerPin extends StatelessWidget {
  const MapMarkerPin({
    super.key,
    required this.title,
    required this.portionCount,
    required this.status,
    required this.onTap,
    this.isSelected = false,
  });

  final String title;
  final int portionCount;
  final MapListingStatus status;
  final VoidCallback onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final urgent = status == MapListingStatus.segeraHabis;
    final fill = urgent ? AppColors.amber : AppColors.primary;
    final size = isSelected ? 48.0 : 40.0;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (isSelected)
            Container(
              constraints: const BoxConstraints(maxWidth: 150),
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.r8),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.pinShadow,
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.badge.copyWith(fontSize: 12),
              ),
            ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fill,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.surface, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.pinShadow,
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              '$portionCount',
              style: AppTextStyles.button.copyWith(
                fontSize: isSelected ? 17 : 15,
                color: AppColors.surface,
              ),
            ),
          ),
          Container(
            width: 4,
            height: 8,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ],
      ),
    );
  }
}
