import 'package:first_project/features/donasi/data/donation_api_service.dart';
import 'package:first_project/features/donasi/data/food_listing.dart';

/// Offline [DonationApiService] that behaves like a healthy server.
///
/// In widget tests every real HTTP call returns 400, which made
/// FoodListingRepository roll back listings added by the test (and then
/// auto-cancel their claims). Tests pass this fake instead.
class FakeDonationApiService extends DonationApiService {
  @override
  Future<List<FoodListing>?> getDonations({
    String? categoryId,
    String? pickupPointId,
    bool? isHalal,
    bool? isUrgent,
    String? search,
  }) async =>
      null; // keep the repository's local seed data

  @override
  Future<FoodListing?> createDonation(FoodListing listing, {String? imagePath}) async =>
      listing;

  @override
  Future<FoodListing?> updateDonation(FoodListing listing) async => listing;

  @override
  Future<bool> cancelDonation(String id) async => true;

  @override
  Future<DonorStats?> getStats() async => null;
}
