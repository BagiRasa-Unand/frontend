import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// The user's position: a dot with a white ring inside a soft halo.
class MapUserLocationMarker extends StatelessWidget {
  const MapUserLocationMarker({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.gpsHaloOuter,
          shape: BoxShape.circle,
        ),
        child: Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.primaryDeep,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.surface, width: 3),
            boxShadow: const [
              BoxShadow(
                color: AppColors.pinShadow,
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
