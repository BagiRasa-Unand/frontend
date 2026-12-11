import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:first_project/core/app_session.dart';
import 'package:first_project/features/donasi/data/food_listing.dart';
import 'package:first_project/features/donasi/data/food_listing_repository.dart';
import 'package:first_project/features/klaim/data/claim_repository.dart';
import 'package:first_project/features/klaim/logic/claim_form_controller.dart';
import 'package:first_project/features/klaim/presentation/claim_form_sheet.dart';
import 'package:first_project/features/lokasi/data/pickup_point_repository.dart';

import 'helpers/fake_donation_api.dart';

void main() {
  final now = DateTime(2026, 10, 18, 12, 0);

  FoodListing makeListing({
    String id = 'food-test',
    String donorId = 'donor-other',
    int remaining = 5,
    int total = 5,
  }) {
    return FoodListing(
      id: id,
      donorId: donorId,
      donorName: 'Stan Uji Coba',
      name: 'Nasi Ayam Bakar Madu',
      foodType: FoodType.makananBerat,
      description: 'Enak dan bergizi',
      quantityTotal: total,
      quantityRemaining: remaining,
      pickupPointId: 'pp-001',
      createdAt: now.subtract(const Duration(hours: 1)),
      expiresAt: now.add(const Duration(hours: 2)),
    );
  }

  group('ClaimFormController Logic', () {
    test('initial state and computed variant normal when stock is available', () {
      final foodRepo = FoodListingRepository(apiService: FakeDonationApiService());
      final claimRepo = ClaimRepository(foodRepo: foodRepo, clock: () => now);
      final listing = makeListing(remaining: 5);
      foodRepo.add(listing);

      final controller = ClaimFormController(
        listing: listing,
        claimRepository: claimRepo,
      );

      expect(controller.quantity, 1);
      expect(controller.maxQuantity, 2); // hard cap: 2 portions per claim
      expect(controller.minQuantity, 1);
      expect(controller.computedVariant, ClaimFormVariant.normal);
      expect(controller.variant, ClaimFormVariant.normal);
    });

    test('increment and decrement stay within the 2-portion cap', () {
      final foodRepo = FoodListingRepository(apiService: FakeDonationApiService());
      final claimRepo = ClaimRepository(foodRepo: foodRepo, clock: () => now);
      final listing = makeListing(remaining: 3);
      foodRepo.add(listing);

      final controller = ClaimFormController(
        listing: listing,
        claimRepository: claimRepo,
      );

      expect(controller.canDecrement, isFalse);
      expect(controller.canIncrement, isTrue);

      controller.increment();
      expect(controller.quantity, 2);
      expect(controller.canDecrement, isTrue);
      expect(controller.canIncrement, isFalse); // cap reached

      controller.increment(); // Should not exceed max
      expect(controller.quantity, 2);

      controller.decrement();
      expect(controller.quantity, 1);
    });

    test('variant changes dynamically to queue when quantity exceeds availableToRequest', () {
      final foodRepo = FoodListingRepository(apiService: FakeDonationApiService());
      final claimRepo = ClaimRepository(foodRepo: foodRepo, clock: () => now);
      final listing = makeListing(remaining: 3);
      foodRepo.add(listing);

      // Submit claim by dummy user for 2 portions -> availableToRequest becomes 1
      claimRepo.submitClaim(
        listing: listing,
        claimantId: 'user-other',
        claimantName: 'Other',
        quantity: 2,
      );

      final controller = ClaimFormController(
        listing: listing,
        claimRepository: claimRepo,
      );

      // Quantity 1 <= available (1) -> normal
      expect(controller.quantity, 1);
      expect(controller.computedVariant, ClaimFormVariant.normal);

      // Quantity 2 > available (1) -> queue
      controller.increment();
      expect(controller.quantity, 2);
      expect(controller.computedVariant, ClaimFormVariant.queue);
      expect(controller.queuePositionForNewClaim, 1);
    });

    test('variant is blocked when claimant already has an active claim', () {
      final foodRepo = FoodListingRepository(apiService: FakeDonationApiService());
      final claimRepo = ClaimRepository(foodRepo: foodRepo, clock: () => now);
      final listing = makeListing(remaining: 3);
      foodRepo.add(listing);

      // Current user submits claim
      claimRepo.submitClaim(
        listing: listing,
        claimantId: kCurrentUserId,
        claimantName: kCurrentUserName,
        quantity: 1,
      );

      final controller = ClaimFormController(
        listing: listing,
        claimRepository: claimRepo,
      );

      expect(controller.hasActiveClaim, isTrue);
      expect(controller.computedVariant, ClaimFormVariant.blocked);
      expect(controller.canIncrement, isFalse);
      expect(controller.canDecrement, isFalse);
    });

    test('allows selecting up to 2 portions to join FIFO queue when remaining is 1 or 0', () {
      final foodRepo = FoodListingRepository(apiService: FakeDonationApiService());
      final claimRepo = ClaimRepository(foodRepo: foodRepo, clock: () => now);

      final oneLeft = makeListing(id: 'food-one', total: 10, remaining: 1);
      foodRepo.add(oneLeft);
      final ctrlOne = ClaimFormController(
        listing: oneLeft,
        claimRepository: claimRepo,
      );
      expect(ctrlOne.maxQuantity, 2);
      expect(ctrlOne.computedVariant, ClaimFormVariant.normal);
      expect(ctrlOne.canIncrement, isTrue);
      ctrlOne.increment();
      expect(ctrlOne.quantity, 2);
      expect(ctrlOne.computedVariant, ClaimFormVariant.queue);

      final zeroLeft = makeListing(id: 'food-zero', total: 8, remaining: 0);
      foodRepo.add(zeroLeft);
      final ctrlZero = ClaimFormController(
        listing: zeroLeft,
        claimRepository: claimRepo,
      );
      expect(ctrlZero.maxQuantity, 2);
      expect(ctrlZero.computedVariant, ClaimFormVariant.queue);
      expect(ctrlZero.canIncrement, isTrue);
      ctrlZero.increment();
      expect(ctrlZero.quantity, 2);
      expect(ctrlZero.computedVariant, ClaimFormVariant.queue);
    });
  });

  group('ClaimFormSheet Widget UI', () {
    testWidgets('renders all sheet components and handles claim submission', (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      final foodRepo = FoodListingRepository(apiService: FakeDonationApiService());
      final claimRepo = ClaimRepository(foodRepo: foodRepo, clock: () => now);
      final pickupRepo = PickupPointRepository();
      final listing = makeListing(remaining: 5);
      foodRepo.add(listing);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: foodRepo),
            ChangeNotifierProvider.value(value: claimRepo),
            ChangeNotifierProvider.value(value: pickupRepo),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showClaimSheet(context, listing),
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );

      // Tap open button
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Verify Header & Components
      expect(find.text('Klaim makanan'), findsOneWidget);
      expect(find.text('Nasi Ayam Bakar Madu'), findsOneWidget);
      expect(find.text('Berapa porsi?'), findsOneWidget);
      expect(find.text('Maks. 2 porsi per klaim, supaya semua kebagian.'), findsOneWidget);
      expect(find.textContaining('Donatur akan menyetujui klaimmu'), findsOneWidget);
      expect(find.text('Ajukan klaim'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);

      // Increment quantity
      final plusButton = find.byIcon(Icons.add_rounded);
      await tester.tap(plusButton);
      await tester.pumpAndSettle();

      expect(find.text('2'), findsOneWidget);

      // Submit Claim
      final submitButton = find.text('Ajukan klaim');
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      // Sheet closed and snackbar appears
      expect(find.text('Klaim diajukan'), findsOneWidget);
      // Pushed ClaimDetailScreen
      expect(find.text('Detail klaim'), findsOneWidget);
    });
  });
}
