import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:first_project/core/app_session.dart';
import 'package:first_project/features/donasi/data/food_listing.dart';
import 'package:first_project/features/donasi/data/food_listing_repository.dart';
import 'package:first_project/features/klaim/data/claim.dart';
import 'package:first_project/features/klaim/data/claim_repository.dart';
import 'package:first_project/features/klaim/logic/claim_history_controller.dart';
import 'package:first_project/features/klaim/presentation/claim_history_screen.dart';
import 'package:first_project/features/lokasi/data/pickup_point.dart';
import 'package:first_project/features/lokasi/data/pickup_point_repository.dart';
import 'package:first_project/features/notifikasi/data/notification_repository.dart';
import 'package:first_project/features/profil/presentation/profile_tab.dart';

import 'helpers/fake_donation_api.dart';

void main() {
  final now = DateTime(2026, 10, 18, 12, 0);

  FoodListing makeListing({
    required String id,
    required String name,
    int remaining = 10,
    int total = 10,
  }) {
    return FoodListing(
      id: id,
      donorId: 'donor-vendor',
      donorName: 'Stan Teknik',
      name: name,
      foodType: FoodType.makananBerat,
      description: 'Makanan lezat surplus',
      quantityTotal: total,
      quantityRemaining: remaining,
      pickupPointId: 'pp-001',
      createdAt: now.subtract(const Duration(hours: 2)),
      expiresAt: now.add(const Duration(hours: 3)),
    );
  }

  PickupPoint makePickupPoint() {
    return PickupPoint(
      id: 'pp-001',
      name: 'Kantin Teknik Sisfo (Stan 04)',
      address: 'Gedung Teknik Lt 1',
      latitude: -0.9140,
      longitude: 100.4590,
      openTime: '08:00',
      closeTime: '17:00',
    );
  }

  group('ClaimHistoryController Logic', () {
    test('computes totalAcceptedQuantity, level, carbon savings and filters claims correctly', () {
      final foodRepo = FoodListingRepository(apiService: FakeDonationApiService());
      final claimRepo = ClaimRepository(foodRepo: foodRepo, clock: () => now);
      final pickupRepo = PickupPointRepository();

      final l1 = makeListing(id: 'food-1', name: 'Nasi Ayam Bakar');
      final l2 = makeListing(id: 'food-2', name: 'Paket Aneka Jajan');
      final l3 = makeListing(id: 'food-3', name: 'Nasi Kotak Ayam G');
      final l4 = makeListing(id: 'food-4', name: 'Sandwich Gandum');
      foodRepo.add(l1);
      foodRepo.add(l2);
      foodRepo.add(l3);
      foodRepo.add(l4);

      // Claim 1: Accepted (qty 2)
      final c1Res = claimRepo.submitClaim(
        listing: l1,
        claimantId: kCurrentUserId,
        claimantName: 'Saya',
        quantity: 2,
      );
      claimRepo.acceptClaim(c1Res.claim!.id, actorId: 'donor-vendor');

      // Claim 2: Accepted (qty 3)
      final c2Res = claimRepo.submitClaim(
        listing: l2,
        claimantId: kCurrentUserId,
        claimantName: 'Saya',
        quantity: 3,
      );
      claimRepo.acceptClaim(c2Res.claim!.id, actorId: 'donor-vendor');

      // Claim 3: Rejected (qty 1)
      final c3Res = claimRepo.submitClaim(
        listing: l3,
        claimantId: kCurrentUserId,
        claimantName: 'Saya',
        quantity: 1,
      );
      claimRepo.rejectClaim(c3Res.claim!.id, actorId: 'donor-vendor', reason: 'Stok habis');

      // Claim 4: Cancelled (qty 1)
      final c4Res = claimRepo.submitClaim(
        listing: l4,
        claimantId: kCurrentUserId,
        claimantName: 'Saya',
        quantity: 1,
      );
      claimRepo.cancelClaim(c4Res.claim!.id, actorId: kCurrentUserId);

      final controller = ClaimHistoryController(
        claimRepo: claimRepo,
        foodRepo: foodRepo,
        pickupRepo: pickupRepo,
      );

      // totalSaved = 2 + 3 = 5
      expect(controller.totalSaved, 5);
      expect(controller.level, 1);
      expect(controller.remainingToNextLevel, 1); // target 6, remaining 1
      expect(controller.levelProgress, closeTo(5 / 6, 0.001));

      // Counts per filter
      expect(controller.countFor(ClaimHistoryFilter.semua), 4);
      expect(controller.countFor(ClaimHistoryFilter.diterima), 2);
      expect(controller.countFor(ClaimHistoryFilter.ditolak), 1);
      expect(controller.countFor(ClaimHistoryFilter.dibatalkan), 1);

      // Filter switching
      expect(controller.claims.length, 4);

      controller.setFilter(ClaimHistoryFilter.diterima);
      expect(controller.claims.length, 2);
      expect(controller.claims.every((c) => c.status == ClaimStatus.diterima), isTrue);

      controller.setFilter(ClaimHistoryFilter.ditolak);
      expect(controller.claims.length, 1);
      expect(controller.claims.first.status, ClaimStatus.ditolak);

      controller.setFilter(ClaimHistoryFilter.dibatalkan);
      expect(controller.claims.length, 1);
      expect(controller.claims.first.status, ClaimStatus.dibatalkan);

      controller.dispose();
    });

    test('updates automatically when ClaimRepository changes', () {
      final foodRepo = FoodListingRepository(apiService: FakeDonationApiService());
      final claimRepo = ClaimRepository(foodRepo: foodRepo, clock: () => now);
      final pickupRepo = PickupPointRepository();

      final controller = ClaimHistoryController(
        claimRepo: claimRepo,
        foodRepo: foodRepo,
        pickupRepo: pickupRepo,
      );

      var notified = false;
      controller.addListener(() => notified = true);

      final l1 = makeListing(id: 'food-new', name: 'Roti Coklat');
      foodRepo.add(l1);

      claimRepo.submitClaim(
        listing: l1,
        claimantId: kCurrentUserId,
        claimantName: 'Saya',
        quantity: 2,
      );

      expect(notified, isTrue);
      expect(controller.allClaims.length, 1);

      controller.dispose();
    });
  });

  group('ClaimHistoryScreen Widget UI', () {
    Widget buildTestWidget({
      required FoodListingRepository foodRepo,
      required ClaimRepository claimRepo,
      required PickupPointRepository pickupRepo,
    }) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: foodRepo),
          ChangeNotifierProvider.value(value: claimRepo),
          ChangeNotifierProvider.value(value: pickupRepo),
        ],
        child: const MaterialApp(
          home: ClaimHistoryScreen(),
        ),
      );
    }

    testWidgets('renders header, summary card, filter chips, and card list', (tester) async {
      final foodRepo = FoodListingRepository(apiService: FakeDonationApiService());
      final claimRepo = ClaimRepository(foodRepo: foodRepo, clock: () => now);
      final pickupRepo = PickupPointRepository();

      final pp = makePickupPoint();
      pickupRepo.add(pp);

      final l1 = makeListing(id: 'food-1', name: 'Nasi Ayam Bakar');
      foodRepo.add(l1);

      final res = claimRepo.submitClaim(
        listing: l1,
        claimantId: kCurrentUserId,
        claimantName: 'Saya',
        quantity: 2,
      );
      claimRepo.acceptClaim(res.claim!.id, actorId: 'donor-vendor');

      await tester.pumpWidget(
        buildTestWidget(
          foodRepo: foodRepo,
          claimRepo: claimRepo,
          pickupRepo: pickupRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Header
      expect(find.text('Riwayat klaim'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

      // Progress card
      expect(find.text('2 porsi'), findsOneWidget);
      expect(find.text('makanan sudah kamu selamatkan'), findsOneWidget);
      expect(find.text('Pemula'), findsOneWidget);
      expect(find.text('Selamatkan 4 porsi lagi untuk jadi Penyelamat.'), findsOneWidget);

      // Filter chips
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Diterima'), findsWidgets);
      expect(find.text('Ditolak'), findsOneWidget);
      expect(find.text('Dibatalkan'), findsOneWidget);

      // Food card
      expect(find.text('Nasi Ayam Bakar'), findsOneWidget);
    });

    testWidgets('empty state shows until a claim exists', (tester) async {
      final foodRepo = FoodListingRepository(apiService: FakeDonationApiService());
      final claimRepo = ClaimRepository(foodRepo: foodRepo, clock: () => now);
      final pickupRepo = PickupPointRepository();

      await tester.pumpWidget(
        buildTestWidget(
          foodRepo: foodRepo,
          claimRepo: claimRepo,
          pickupRepo: pickupRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Initially empty because no claims exist
      expect(find.text('Belum ada riwayat klaim'), findsOneWidget);
      expect(find.text('Semua makanan yang pernah kamu klaim akan tercatat di sini.'), findsOneWidget);

      // Add a claim
      final l1 = makeListing(id: 'food-1', name: 'Paket Aneka Jajan');
      foodRepo.add(l1);
      final res = claimRepo.submitClaim(
        listing: l1,
        claimantId: kCurrentUserId,
        claimantName: 'Saya',
        quantity: 1,
      );
      claimRepo.acceptClaim(res.claim!.id, actorId: 'donor-vendor');

      await tester.pumpAndSettle();
      expect(find.text('Paket Aneka Jajan'), findsOneWidget);
      expect(find.text('Belum ada riwayat klaim'), findsNothing);
    });

    testWidgets('ProfileTab has Riwayat klaim entry and navigates to ClaimHistoryScreen', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await AppSession.instance.signIn(
        userId: 'student-test-1',
        fullName: 'Mahasiswa Uji',
        email: 'mhs@bagirasa.com',
        role: 'PENERIMA',
        accessToken: 'test-token',
      );
      addTearDown(AppSession.instance.signOut);

      final foodRepo = FoodListingRepository(apiService: FakeDonationApiService());
      final claimRepo = ClaimRepository(foodRepo: foodRepo, clock: () => now);
      final pickupRepo = PickupPointRepository();
      final notifRepo = NotificationRepository();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: foodRepo),
            ChangeNotifierProvider.value(value: claimRepo),
            ChangeNotifierProvider.value(value: pickupRepo),
            ChangeNotifierProvider.value(value: notifRepo),
          ],
          child: const MaterialApp(
            home: ProfileTab(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final entry = find.text('Riwayat klaim');
      await tester.scrollUntilVisible(
        entry,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(entry, findsOneWidget);

      // Tap button and verify navigation to ClaimHistoryScreen
      await tester.tap(entry);
      await tester.pumpAndSettle();

      expect(find.byType(ClaimHistoryScreen), findsOneWidget);
      expect(find.text('Riwayat klaim'), findsOneWidget);
    });
  });
}

