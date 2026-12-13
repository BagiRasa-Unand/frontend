import 'dart:async';

import 'package:flutter/material.dart';

import 'widgets/app_snack_bar.dart';
import '../features/donasi/data/food_listing_repository.dart';
import '../features/klaim/data/claim_repository.dart';
import '../features/notifikasi/data/app_notification.dart';
import '../features/notifikasi/data/notification_repository.dart';
import 'app_session.dart';

/// Refreshes the shared data from the backend every [interval] while someone
/// is signed in, so changes made on another account show up without
/// reopening the app: edited or deleted donations, new incoming claims,
/// claim decisions and new notifications (with a banner for new ones).
class ServerSync {
  ServerSync._();

  static const interval = Duration(seconds: 8);
  static Timer? _timer;

  static void start({
    required FoodListingRepository foodRepo,
    required ClaimRepository claimRepo,
    required NotificationRepository notifRepo,
    required GlobalKey<NavigatorState> navigatorKey,
  }) {
    notifRepo.onNewFromServer = (fresh) => _showBanner(navigatorKey, fresh);
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) {
      if (!AppSession.instance.isSignedIn) return;
      foodRepo.fetchFromApi(silent: true);
      claimRepo.syncFromBackend();
      notifRepo.fetchFromApi(silent: true);
    });
  }

  static void _showBanner(
    GlobalKey<NavigatorState> key,
    List<AppNotification> fresh,
  ) {
    final context = key.currentState?.overlay?.context;
    if (context == null) return;
    final first = fresh.first;
    final more = fresh.length > 1 ? ' (+${fresh.length - 1} lainnya)' : '';
    AppSnackBar.show(
      context,
      AppSnackBar.create(
        content: Text(
          '${first.title} — ${first.body}$more',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        duration: const Duration(seconds: 5),
        tone: AppSnackBarTone.info,
      ),
    );
  }
}
