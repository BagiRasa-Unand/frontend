import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/app_session.dart';
import 'core/server_sync.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';
import 'features/donasi/data/food_listing_repository.dart';
import 'features/klaim/data/claim_repository.dart';
import 'features/klaim/logic/claim_notification_mapper.dart';
import 'features/lokasi/data/location_service.dart';
import 'features/lokasi/data/pickup_point_repository.dart';
import 'features/notifikasi/data/notification_repository.dart';

/// Kunci navigator global agar NotificationService dapat membuka layar
/// ketika notifikasi ditekan saat aplikasi di background maupun terminated.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final NotificationService notificationService = NotificationService(
  navigatorKey,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint(
    '✅ Firebase terhubung ke project: ${Firebase.app().options.projectId}',
  );
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  // Restore the saved login first, so repositories created below already
  // send the user's token on their first requests.
  await AppSession.instance.restore();
  await notificationService.init();
  // Lock to portrait – BagiRasa is portrait-only (390 × 844 baseline).
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const BagiRasaApp());
}

class BagiRasaApp extends StatelessWidget {
  const BagiRasaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Singleton repository shared across the whole app.
        ChangeNotifierProvider(create: (_) => LocationService()),
        ChangeNotifierProvider(create: (_) => PickupPointRepository()),
        ChangeNotifierProvider(create: (_) => FoodListingRepository()),
        ChangeNotifierProvider(create: (_) => NotificationRepository()),
        ChangeNotifierProvider(
          create: (context) {
            final foodRepo = context.read<FoodListingRepository>();
            final repo = ClaimRepository(foodRepo: foodRepo);
            final notifRepo = context.read<NotificationRepository>();
            final pickupRepo = context.read<PickupPointRepository>();
            notificationService.attachRepositories(
              notificationRepo: notifRepo,
              foodRepo: foodRepo,
              claimRepo: repo,
            );
            repo.onEvent = (event) {
              final notif = mapClaimEventToNotification(
                event,
                foodRepo: repo.foodRepo,
                pickupRepo: pickupRepo,
              );
              if (notif != null) {
                notifRepo.add(notif);
              }
            };
            repo.startTicker();
            ServerSync.start(
              foodRepo: foodRepo,
              claimRepo: repo,
              notifRepo: notifRepo,
              navigatorKey: navigatorKey,
            );
            // Sinkronisasi data riwayat klaim dari server backend jika online
            repo.syncFromBackend();
            if (kShowDemoControls) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                repo.seedDemoData();
              });
            }
            return repo;
          },
        ),
      ],
      child: MaterialApp(
        title: 'BagiRasa - Penyaluran Makanan Surplus Kampus',
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        theme: AppTheme.light,
        home: const SplashScreen(),
      ),
    );
  }
}
