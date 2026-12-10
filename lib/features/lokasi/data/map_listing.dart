import '../../donasi/data/food_listing.dart';

/// Availability shown on the map.
enum MapListingStatus { tersedia, segeraHabis }

/// An active donation as shown on the map. Built only from real data.
class MapListing {
  const MapListing({
    required this.id,
    required this.name,
    required this.pickupPointId,
    required this.pickupPointName,
    required this.foodType,
    required this.pickupDeadline,
    required this.status,
    required this.portionCount,
    this.photoPath,
  });

  final String id;
  final String name;
  final String pickupPointId;
  final String pickupPointName;
  final FoodType foodType;
  final DateTime pickupDeadline;
  final MapListingStatus status;
  final int portionCount;
  final String? photoPath;

  factory MapListing.fromFoodListing(
    FoodListing food, {
    required DateTime now,
    String pickupPointName = '',
  }) {
    return MapListing(
      id: food.id,
      name: food.name,
      pickupPointId: food.pickupPointId,
      pickupPointName: pickupPointName,
      foodType: food.foodType,
      pickupDeadline: food.expiresAt,
      status: food.statusAt(now) == ListingStatus.segeraHabis
          ? MapListingStatus.segeraHabis
          : MapListingStatus.tersedia,
      portionCount: food.quantityRemaining,
      photoPath: food.photoPath,
    );
  }
}
