import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/chunky_button.dart';
import '../data/pickup_point_repository.dart';

/// Pilih Lokasi Manual — the pin stays in the centre and the user moves the
/// map under it (Apple Maps style). Pops with the chosen [LatLng], or null.
///
/// When [initialPosition] is given (editing an existing pin) the map opens
/// there and it can be confirmed as is. Otherwise [kCampusCenter] is only the
/// initial camera, never a chosen position: the confirm button stays disabled
/// until the user has moved the map.
class ManualLocationPickerScreen extends StatefulWidget {
  const ManualLocationPickerScreen({super.key, this.initialPosition});

  final LatLng? initialPosition;

  @override
  State<ManualLocationPickerScreen> createState() =>
      _ManualLocationPickerScreenState();
}

class _ManualLocationPickerScreenState
    extends State<ManualLocationPickerScreen> {
  final MapController _mapController = MapController();
  late LatLng _center = widget.initialPosition ?? kCampusCenter;
  late bool _hasMoved = widget.initialPosition != null;
  bool _dragging = false;

  void _onPositionChanged(MapCamera camera, bool hasGesture) {
    if (!hasGesture) return;
    setState(() {
      _center = camera.center;
      _hasMoved = true;
      _dragging = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Listener(
            onPointerUp: (_) => setState(() => _dragging = false),
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _center,
                initialZoom: 16.5,
                onPositionChanged: _onPositionChanged,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.bagirasa.unand',
                ),
              ],
            ),
          ),
          // Centre pin — the tip sits exactly on the map centre.
          IgnorePointer(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: _CenterPin.height),
                child: _CenterPin(lifted: _dragging),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                alignment: Alignment.topLeft,
                child: Tooltip(
                  message: 'Kembali',
                  child: Material(
                    color: AppColors.surface,
                    shape: const CircleBorder(),
                    elevation: 3,
                    shadowColor: AppColors.sheetShadow,
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      customBorder: const CircleBorder(),
                      child: const SizedBox(
                        width: 46,
                        height: 46,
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
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _ConfirmSheet(
              center: _center,
              hasMoved: _hasMoved,
              onConfirm: () => Navigator.of(context).pop(_center),
            ),
          ),
        ],
      ),
    );
  }
}

/// Green pin with a white ring; lifts slightly while the map is dragged.
class _CenterPin extends StatelessWidget {
  const _CenterPin({required this.lifted});

  static const double height = 60;

  final bool lifted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AnimatedSlide(
            offset: Offset(0, lifted ? -0.18 : 0),
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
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
                  child: const Icon(
                    Icons.person_pin_circle_rounded,
                    size: 20,
                    color: AppColors.surface,
                  ),
                ),
                Container(width: 3, height: 12, color: AppColors.primaryDark),
              ],
            ),
          ),
          // Ground dot marks the exact point.
          Container(
            width: 8,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.pinShadow,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({
    required this.center,
    required this.hasMoved,
    required this.onConfirm,
  });

  final LatLng center;
  final bool hasMoved;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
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
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Pilih lokasimu', style: AppTextStyles.sectionTitle),
              const SizedBox(height: 4),
              Text(
                hasMoved
                    ? '${center.latitude.toStringAsFixed(5)}, '
                          '${center.longitude.toStringAsFixed(5)}'
                    : 'Geser peta sampai pin tepat di lokasimu.',
                style: AppTextStyles.caption.copyWith(
                  fontSize: 14,
                  fontFeatures: hasMoved
                      ? const [FontFeature.tabularFigures()]
                      : null,
                ),
              ),
              const SizedBox(height: 18),
              ChunkyButton(
                label: 'Gunakan lokasi ini',
                height: 54,
                borderRadius: AppRadius.r14,
                onTap: hasMoved ? onConfirm : null,
              ),
              const SizedBox(height: 10),
              Text(
                '© OpenStreetMap contributors',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
