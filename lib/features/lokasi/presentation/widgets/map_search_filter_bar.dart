import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../logic/map_controller.dart';

/// Floating search field (Apple Maps style) with Duolingo-style filter chips.
class MapSearchFilterBar extends StatelessWidget {
  const MapSearchFilterBar({
    super.key,
    required this.activeFilter,
    required this.onFilterChanged,
    required this.onSearchChanged,
  });

  final MapFilterType activeFilter;
  final ValueChanged<MapFilterType> onFilterChanged;
  final ValueChanged<String> onSearchChanged;

  static const Map<MapFilterType, String> _labels = {
    MapFilterType.semua: 'Semua',
    MapFilterType.terdekat: 'Terdekat',
    MapFilterType.segeraHabis: 'Segera habis',
    MapFilterType.makananBerat: 'Makanan berat',
    MapFilterType.camilan: 'Camilan',
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Material(
            color: AppColors.surface,
            elevation: 3,
            shadowColor: AppColors.sheetShadow,
            borderRadius: BorderRadius.circular(AppRadius.r16),
            child: TextField(
              onChanged: onSearchChanged,
              textInputAction: TextInputAction.search,
              style: AppTextStyles.body.copyWith(fontSize: 16),
              decoration: InputDecoration(
                hintText: 'Cari makanan atau lokasi',
                hintStyle: AppTextStyles.body.copyWith(
                  fontSize: 16,
                  color: AppColors.slate,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.slate,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final entry in _labels.entries)
                _FilterChip(
                  label: entry.value,
                  icon: entry.key == MapFilterType.terdekat
                      ? Icons.near_me_rounded
                      : null,
                  selected: activeFilter == entry.key,
                  onTap: () => onFilterChanged(entry.key),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final IconData? icon;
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
          margin: const EdgeInsets.only(bottom: 3),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            boxShadow: [
              BoxShadow(
                color: selected ? AppColors.primaryDark : AppColors.handle,
                blurRadius: 0,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: AppTextStyles.chip.copyWith(fontSize: 13, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
