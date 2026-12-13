import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/chunky_button.dart';
import '../data/location_platform.dart';
import '../data/pickup_point.dart';
import '../data/pickup_point_repository.dart';
import '../data/route_service.dart';
import '../logic/route_controller.dart';
import 'location_gate_view.dart';
import 'widgets/map_user_location_marker.dart';
import 'widgets/route_bottom_card.dart';

/// Rute — full-screen map with two floating round buttons and one bottom
/// sheet. Distances/times that are not from OSRM are labelled as estimates.
class RouteScreen extends StatelessWidget {
  const RouteScreen({
    super.key,
    required this.pickupPointId,
    this.pickupDeadline,
    this.listingName,
    this.routeService,
    this.locationPlatform,
  });

  final String pickupPointId;
  final DateTime? pickupDeadline;
  final String? listingName;
  final RouteService? routeService;
  final LocationPlatform? locationPlatform;

  @override
  Widget build(BuildContext context) {
    final point = context.read<PickupPointRepository>().getById(pickupPointId);
    if (point == null) return const _PointNotFound();
    return _RouteView(screen: this, point: point);
  }
}

class _RouteView extends StatefulWidget {
  const _RouteView({required this.screen, required this.point});

  final RouteScreen screen;
  final PickupPoint point;

  @override
  State<_RouteView> createState() => _RouteViewState();
}

class _RouteViewState extends State<_RouteView> {
  final MapController _mapController = MapController();
  late final RouteController _controller;
  late final LatLng _destination;

  @override
  void initState() {
    super.initState();
    _destination = LatLng(widget.point.latitude, widget.point.longitude);
    _controller = RouteController(
      routeService: widget.screen.routeService ?? RouteService(),
      locationPlatform:
          widget.screen.locationPlatform ?? const GeolocatorLocationPlatform(),
      destination: _destination,
      pickupPointName: widget.point.name,
      pickupDeadline: widget.screen.pickupDeadline,
      onArrived: () {
        if (!mounted) return;
        AppSnackBar.show(
          context,
          AppSnackBar.create(
            content: const Text('Kamu sudah sampai di titik pengambilan'),
            tone: AppSnackBarTone.info,
          ),
        );
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _requestUserLocation());
  }

  Future<void> _requestUserLocation() async {
    final result = await ensureLocation(context, allowManual: true);
    if (!mounted) return;
    if (!result.cancelled && result.position != null) {
      _controller.setInitialLocation(result.position);
      _fitBounds(result.position!);
    } else {
      _controller.setInitialLocation(null);
      _mapController.move(_destination, 16.5);
    }
  }

  void _fitBounds(LatLng from) {
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints([from, _destination]),
        padding: const EdgeInsets.fromLTRB(48, 120, 48, 360),
      ),
    );
  }

  void _recenter() {
    final pos = _controller.currentPosition;
    if (pos != null) {
      _fitBounds(pos);
    } else {
      _mapController.move(_destination, 16.5);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final route = _controller.routeResult;
          final position = _controller.currentPosition;
          final isEstimate = route?.isEstimate ?? true;

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _destination,
                  initialZoom: 16.5,
                  minZoom: 13,
                  maxZoom: 18.5,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.bagirasa.unand',
                  ),
                  if (route != null && route.points.isNotEmpty)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: route.points,
                          strokeWidth: isEstimate ? 7 : 10,
                          color: AppColors.surface,
                        ),
                        Polyline(
                          points: route.points,
                          strokeWidth: isEstimate ? 4 : 6,
                          color: AppColors.primary,
                          pattern: isEstimate
                              ? StrokePattern.dashed(segments: const [10, 8])
                              : const StrokePattern.solid(),
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _destination,
                        width: 48,
                        height: 56,
                        alignment: Alignment.topCenter,
                        child: const _DestinationPin(),
                      ),
                      if (position != null)
                        Marker(
                          point: position,
                          width: 160,
                          height: 95,
                          child: const MapUserLocationMarker(),
                        ),
                    ],
                  ),
                ],
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      _FloatingRoundButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Kembali',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      _FloatingRoundButton(
                        icon: Icons.my_location_rounded,
                        tooltip: 'Pusatkan peta',
                        onTap: _recenter,
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: RouteBottomCard(
                  controller: _controller,
                  pickupPointName: widget.point.name,
                  address: widget.point.address,
                  listingName: widget.screen.listingName,
                  onRequestLocation: _requestUserLocation,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FloatingRoundButton extends StatelessWidget {
  const _FloatingRoundButton({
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
        color: AppColors.surface,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: AppColors.sheetShadow,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(icon, size: 22, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

/// Green pin with a white ring and a small tail.
class _DestinationPin extends StatelessWidget {
  const _DestinationPin();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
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
            Icons.storefront_rounded,
            size: 20,
            color: AppColors.surface,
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
    );
  }
}

class _PointNotFound extends StatelessWidget {
  const _PointNotFound();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: _FloatingRoundButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Kembali',
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              const Spacer(),
              Image.asset(
                'assets/images/rasi_empty.png',
                width: 112,
                height: 112,
              ),
              const SizedBox(height: 16),
              Text(
                'Titik pengambilan tidak ditemukan',
                style: AppTextStyles.sectionTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Titik ini mungkin sudah dihapus oleh donatur.',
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
