import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../donasi/data/food_listing.dart';
import '../../donasi/data/food_listing_repository.dart';
import '../data/location_service.dart';
import '../data/map_listing.dart';
import '../data/pickup_point.dart';
import '../data/pickup_point_repository.dart';

/// Filter chips on the map.
enum MapFilterType { semua, terdekat, segeraHabis, makananBerat, camilan }

/// State for the map tab: active donations, search, filter, selection and
/// the user's position (only when actually known).
class MapNotifier extends ChangeNotifier {
  MapNotifier(this._pickupRepo, this._foodRepo) {
    _sync();
    _foodRepo.addListener(_sync);
    _pickupRepo.addListener(_sync);
  }

  final PickupPointRepository _pickupRepo;
  final FoodListingRepository _foodRepo;
  final MapController mapController = MapController();

  List<MapListing> _all = [];
  MapFilterType _activeFilter = MapFilterType.semua;
  String _searchQuery = '';
  String? _selectedListingId;
  LatLng? _userLocation;

  MapFilterType get activeFilter => _activeFilter;
  String? get selectedListingId => _selectedListingId;
  LatLng? get userLocation => _userLocation;

  /// Only available or almost-gone donations appear on the map.
  void _sync() {
    final now = DateTime.now();
    _all = _foodRepo
        .getAll()
        .where((food) {
          final status = food.statusAt(now);
          return status == ListingStatus.tersedia ||
              status == ListingStatus.segeraHabis;
        })
        .map(
          (food) => MapListing.fromFoodListing(
            food,
            now: now,
            pickupPointName:
                _pickupRepo.getById(food.pickupPointId)?.name ?? '',
          ),
        )
        .toList();
    notifyListeners();
  }

  void setUserLocation(LatLng position) {
    _userLocation = position;
    notifyListeners();
  }

  /// Real distance from the user to the listing's pickup point, or null when
  /// the user's position (or the point) is unknown.
  double? distanceTo(MapListing listing) {
    final user = _userLocation;
    final point = _pickupRepo.getById(listing.pickupPointId);
    if (user == null || point == null) return null;
    return LocationService.distanceMeters(
      user,
      LatLng(point.latitude, point.longitude),
    );
  }

  List<MapListing> get filteredListings {
    var list = List.of(_all);

    final q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list
          .where(
            (l) =>
                l.name.toLowerCase().contains(q) ||
                l.pickupPointName.toLowerCase().contains(q),
          )
          .toList();
    }

    switch (_activeFilter) {
      case MapFilterType.semua:
        break;
      case MapFilterType.terdekat:
        // Without a position there is nothing to sort by; the screen asks
        // for location before selecting this filter.
        list.sort(
          (a, b) => (distanceTo(a) ?? double.infinity).compareTo(
            distanceTo(b) ?? double.infinity,
          ),
        );
      case MapFilterType.segeraHabis:
        list = list
            .where((l) => l.status == MapListingStatus.segeraHabis)
            .toList();
      case MapFilterType.makananBerat:
        list = list.where((l) => l.foodType == FoodType.makananBerat).toList();
      case MapFilterType.camilan:
        list = list.where((l) => l.foodType == FoodType.camilan).toList();
    }
    return list;
  }

  /// Pickup points that have at least one listing after filtering.
  List<PickupPoint> get activePickupPoints {
    final ids = filteredListings.map((l) => l.pickupPointId).toSet();
    return _pickupRepo.getAll().where((p) => ids.contains(p.id)).toList();
  }

  /// Urgent if any listing at the point is almost gone.
  MapListingStatus statusForPickupPoint(String pickupPointId) {
    return filteredListings.any(
          (l) =>
              l.pickupPointId == pickupPointId &&
              l.status == MapListingStatus.segeraHabis,
        )
        ? MapListingStatus.segeraHabis
        : MapListingStatus.tersedia;
  }

  /// Portions still available at the point (across filtered listings).
  int portionCountForPickupPoint(String pickupPointId) => filteredListings
      .where((l) => l.pickupPointId == pickupPointId)
      .fold(0, (sum, l) => sum + l.portionCount);

  bool isPickupPointSelected(String pickupPointId) => filteredListings.any(
    (l) => l.pickupPointId == pickupPointId && l.id == _selectedListingId,
  );

  void setFilter(MapFilterType filter) {
    _activeFilter = filter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void selectListing(String id) {
    _selectedListingId = id;
    notifyListeners();
    final listing = _all.where((l) => l.id == id).firstOrNull;
    final point = listing == null
        ? null
        : _pickupRepo.getById(listing.pickupPointId);
    if (point != null) {
      mapController.move(
        LatLng(point.latitude, point.longitude),
        mapController.camera.zoom,
      );
    }
  }

  void selectPickupPoint(String pointId) {
    final listing = filteredListings
        .where((l) => l.pickupPointId == pointId)
        .firstOrNull;
    if (listing != null) {
      _selectedListingId = listing.id;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _foodRepo.removeListener(_sync);
    _pickupRepo.removeListener(_sync);
    super.dispose();
  }
}
