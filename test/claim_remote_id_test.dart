import 'dart:async';

import 'package:first_project/features/donasi/data/food_listing.dart';
import 'package:first_project/features/donasi/data/food_listing_repository.dart';
import 'package:first_project/features/klaim/data/claim.dart';
import 'package:first_project/features/klaim/data/claim_api_service.dart';
import 'package:first_project/features/klaim/data/claim_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_donation_api.dart';

/// API fake: createClaim waits on [createGate]; other calls are recorded.
class FakeClaimApi extends ClaimApiService {
  final Completer<Claim?> createGate = Completer<Claim?>();
  final List<String> cancelledIds = [];
  final List<String> decidedIds = [];
  List<Claim>? myClaims;

  @override
  Future<List<Claim>?> getMyClaims() async => myClaims;

  @override
  Future<List<Claim>?> getIncomingClaims() async => null;

  @override
  Future<Claim?> createClaim({required String donationId, required int portionCount}) =>
      createGate.future;

  @override
  Future<Claim?> cancelClaim({required String claimId, String? reason}) async {
    cancelledIds.add(claimId);
    return null;
  }

  @override
  Future<Claim?> decideClaim({
    required String claimId,
    required String action,
    String? reason,
  }) async {
    decidedIds.add(claimId);
    return null;
  }
}

void main() {
  final now = DateTime(2026, 10, 18, 12);

  FoodListing listing() => FoodListing(
        id: 'food-1',
        donorId: 'donor-1',
        donorName: 'Donor',
        name: 'Nasi',
        foodType: FoodType.makananBerat,
        description: '',
        quantityTotal: 5,
        quantityRemaining: 5,
        pickupPointId: 'pp-1',
        createdAt: now,
        expiresAt: now.add(const Duration(hours: 2)),
      );

  Claim serverClaim({ClaimStatus status = ClaimStatus.menunggu}) => Claim(
        id: 'srv-42',
        remoteId: 'srv-42',
        listingId: 'food-1',
        claimantId: 'user-1',
        claimantName: 'User',
        quantity: 1,
        status: status,
        seq: 7,
        createdAt: now,
        code: 'BGR-K7QX',
      );

  late FoodListingRepository foodRepo;
  late FakeClaimApi api;
  late ClaimRepository repo;

  setUp(() {
    foodRepo = FoodListingRepository(apiService: FakeDonationApiService());
    foodRepo.add(listing());
    api = FakeClaimApi();
    repo = ClaimRepository(foodRepo: foodRepo, apiService: api, clock: () => now);
  });

  test('server sync keeps the local id and adds remoteId and code', () async {
    final local = repo
        .submitClaim(listing: listing(), claimantId: 'user-1', claimantName: 'User', quantity: 1)
        .claim!;
    expect(local.remoteId, isNull);

    api.createGate.complete(serverClaim());
    await Future<void>.delayed(Duration.zero);

    final synced = repo.getById(local.id);
    expect(synced, isNotNull, reason: 'screens holding the local id must still find it');
    expect(synced!.remoteId, 'srv-42');
    expect(synced.code, 'BGR-K7QX');
    expect(repo.getById('srv-42')?.id, local.id, reason: 'push notifications use server ids');
  });

  test('cancel before sync is sent to the server once the server id is known', () async {
    final local = repo
        .submitClaim(listing: listing(), claimantId: 'user-1', claimantName: 'User', quantity: 1)
        .claim!;

    repo.cancelClaim(local.id, actorId: 'user-1');
    expect(api.cancelledIds, isEmpty, reason: 'no server id yet');

    api.createGate.complete(serverClaim());
    await Future<void>.delayed(Duration.zero);

    expect(api.cancelledIds, ['srv-42']);
    expect(repo.getById(local.id)!.status, ClaimStatus.dibatalkan,
        reason: 'local cancel must not be overwritten by the server status');
  });

  test('API calls use the server id, not the local id', () async {
    final local = repo
        .submitClaim(listing: listing(), claimantId: 'user-1', claimantName: 'User', quantity: 1)
        .claim!;
    api.createGate.complete(serverClaim());
    await Future<void>.delayed(Duration.zero);

    repo.acceptClaim(local.id, actorId: 'donor-1');
    await Future<void>.delayed(Duration.zero);

    expect(api.decidedIds, ['srv-42']);
  });

  test('syncFromBackend keeps claimant and listing when the server omits them',
      () async {
    final res = repo.submitClaim(
        listing: foodRepo.getById('food-1')!,
        claimantId: 'user-1',
        claimantName: 'User',
        quantity: 1);
    api.createGate.complete(serverClaim());
    await Future<void>.delayed(Duration.zero);

    // Same claim from /claims/my-claims, without recipient fields.
    api.myClaims = [
      Claim(
        id: 'srv-42',
        remoteId: 'srv-42',
        listingId: '',
        claimantId: '',
        claimantName: '',
        quantity: 1,
        status: ClaimStatus.diterima,
        seq: 1,
        createdAt: now,
      ),
    ];
    await repo.syncFromBackend();

    final merged = repo.getById(res.claim!.id)!;
    expect(merged.status, ClaimStatus.diterima);
    expect(merged.claimantId, 'user-1');
    expect(merged.claimantName, 'User');
    expect(merged.listingId, 'food-1');
    expect(merged.code, 'BGR-K7QX');
    expect(repo.getByClaimant('user-1'), hasLength(1));
  });

  test('queuePosition resolves claims by remoteId as well as local id', () async {
    foodRepo.add(FoodListing(
      id: 'food-empty',
      donorId: 'donor-1',
      donorName: 'Donor',
      name: 'Nasi Penuh',
      foodType: FoodType.makananBerat,
      description: '',
      quantityTotal: 5,
      quantityRemaining: 0,
      pickupPointId: 'pp-1',
      createdAt: now,
      expiresAt: now.add(const Duration(hours: 2)),
    ));

    final local = repo
        .submitClaim(
          listing: foodRepo.getById('food-empty')!,
          claimantId: 'user-1',
          claimantName: 'User',
          quantity: 1,
        )
        .claim!;
    expect(local.status, ClaimStatus.antre);

    api.createGate.complete(Claim(
      id: 'srv-99',
      remoteId: 'srv-99',
      listingId: 'food-empty',
      claimantId: 'user-1',
      claimantName: 'User',
      quantity: 1,
      status: ClaimStatus.antre,
      seq: 1,
      createdAt: now,
    ));
    await Future<void>.delayed(Duration.zero);

    expect(repo.queuePosition(local.id), 1);
    expect(repo.queuePosition('srv-99'), 1);
  });
}
