import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../donasi/data/food_listing_repository.dart';
import '../../donasi/presentation/listing_detail_screen.dart';
import '../data/pickup_point_repository.dart';
import '../logic/map_controller.dart';
import 'location_gate_view.dart';
import 'widgets/map_marker_pin.dart';
import 'widgets/map_rescue_bottom_sheet.dart';
import 'widgets/map_search_filter_bar.dart';
import 'widgets/map_user_location_marker.dart';

/// Peta — full-screen map with donation pins, a floating search + chips,
/// a "my location" button and a draggable list of donations.
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => MapNotifier(
        ctx.read<PickupPointRepository>(),
        ctx.read<FoodListingRepository>(),
      ),
      child: const _MapScreenBody(),
    );
  }
}

class _MapScreenBody extends StatelessWidget {
  const _MapScreenBody();

  /// Asks for the position (location gate if needed). Returns true when known.
  Future<bool> _locateUser(BuildContext context, MapNotifier notifier) async {
    final result = await ensureLocation(context, allowManual: false);
    if (result.cancelled || result.position == null) return false;
    notifier.setUserLocation(result.position!);
    return true;
  }

  Future<void> _onFilterChanged(
    BuildContext context,
    MapNotifier notifier,
    MapFilterType filter,
  ) async {
    // "Terdekat" needs a real position to sort by.
    if (filter == MapFilterType.terdekat && notifier.userLocation == null) {
      if (!await _locateUser(context, notifier)) {
        if (!context.mounted) return;
        AppSnackBar.show(
          context,
          AppSnackBar.create(
            content: const Text(
              'Butuh lokasimu untuk mengurutkan dari yang terdekat',
            ),
            tone: AppSnackBarTone.info,
          ),
        );
        return;
      }
    }
    notifier.setFilter(filter);
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<MapNotifier>();
    final listings = notifier.filteredListings;
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          FlutterMap(
            mapController: notifier.mapController,
            options: const MapOptions(
              initialCenter: kCampusCenter, // initial camera only
              initialZoom: 16.5,
              minZoom: 14,
              maxZoom: 18.5,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.bagirasa.unand',
              ),
              if (notifier.userLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: notifier.userLocation!,
                      width: 44,
                      height: 44,
                      child: const MapUserLocationMarker(),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  for (final point in notifier.activePickupPoints)
                    Marker(
                      point: LatLng(point.latitude, point.longitude),
                      width: 160,
                      height: 90,
                      alignment: Alignment.topCenter,
                      child: MapMarkerPin(
                        title: point.name,
                        portionCount: notifier.portionCountForPickupPoint(
                          point.id,
                        ),
                        status: notifier.statusForPickupPoint(point.id),
                        isSelected: notifier.isPickupPointSelected(point.id),
                        onTap: () => notifier.selectPickupPoint(point.id),
                      ),
                    ),
                ],
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: MapSearchFilterBar(
                activeFilter: notifier.activeFilter,
                onFilterChanged: (f) => _onFilterChanged(context, notifier, f),
                onSearchChanged: notifier.setSearchQuery,
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: screenHeight * MapRescueBottomSheet.midSize + 12,
            child: Tooltip(
              message: 'Lokasi saya',
              child: Material(
                color: AppColors.surface,
                shape: const CircleBorder(),
                elevation: 3,
                shadowColor: AppColors.sheetShadow,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () async {
                    if (await _locateUser(context, notifier)) {
                      notifier.mapController.move(notifier.userLocation!, 17);
                    }
                  },
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(
                      Icons.my_location_rounded,
                      size: 22,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          MapRescueBottomSheet(
            listings: listings,
            selectedListingId: notifier.selectedListingId,
            distanceOf: notifier.distanceTo,
            onSelectListing: notifier.selectListing,
            onOpenListing: (listing) => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ListingDetailScreen(
                  listingId: listing.id,
                  showOwnerActions: false,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
