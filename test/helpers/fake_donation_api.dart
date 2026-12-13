import 'package:first_project/features/donasi/data/donation_api_service.dart';
import 'package:first_project/features/donasi/data/food_listing.dart';






class FakeDonationApiService extends DonationApiService {
  @override
  Future<List<FoodListing>?> getDonations({
    String? categoryId,
    String? pickupPointId,
    bool? isHalal,
    bool? isUrgent,
    String? search,
  }) async =>
      null; 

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
