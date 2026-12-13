import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/app_session.dart';
import '../core/widgets/app_snack_bar.dart';
import '../features/auth/data/auth_api_service.dart';
import '../features/donasi/data/food_listing_repository.dart';
import '../features/donasi/presentation/listing_detail_screen.dart';
import '../features/klaim/data/claim_repository.dart';
import '../features/klaim/presentation/claim_detail_screen.dart';
import '../features/notifikasi/data/app_notification.dart';
import '../features/notifikasi/data/notification_repository.dart';

/// Handler untuk pesan FCM yang tiba saat aplikasi berada di background
/// atau sudah ditutup (terminated).
///
/// Harus berupa top-level function dengan anotasi `@pragma('vm:entry-point')`
/// agar tetap berjalan pada isolate terpisah di mode debug maupun release.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Pesan background diterima: ${message.messageId}');
  debugPrint('Data pesan background: ${message.data}');
}

/// Layanan Firebase Cloud Messaging (FCM) terpusat untuk BagiRasa.
/// Mengelola izin notifikasi, registrasi Firebase Installation ID (FID),
/// pesan foreground, background, serta navigasi saat notifikasi ditekan.
class NotificationService {
  NotificationService(this.navigatorKey);

  final GlobalKey<NavigatorState> navigatorKey;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  /// Firebase Installation ID (FID) perangkat ini untuk pengujian via Firebase Console.
  final ValueNotifier<String?> installationId = ValueNotifier<String?>(null);

  /// Status izin notifikasi dari sistem operasi.
  final ValueNotifier<AuthorizationStatus?> authorizationStatus =
      ValueNotifier<AuthorizationStatus?>(null);

  /// Pesan info/error jika perangkat belum mendukung FCM (misal non-Android / tanpa Google Play Services).
  final ValueNotifier<String?> statusNote = ValueNotifier<String?>(null);

  StreamSubscription<String>? _registrationSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedAppSubscription;

  NotificationRepository? _notificationRepo;
  FoodListingRepository? _foodRepo;
  ClaimRepository? _claimRepo;
  RemoteMessage? _pendingInitialMessage;

  String? _sentTokenFor;

  /// Sends this device's FCM registration token to POST /auth/device-token
  /// for the signed-in user, so the backend's pushes reach this phone.
  /// Called when the token arrives and again after login.
  Future<void> syncDeviceToken({AuthApiService? api}) async {
    final token = installationId.value;
    final session = AppSession.instance;
    if (token == null || !session.isSignedIn) return;
    final key = '${session.userId}|$token';
    if (_sentTokenFor == key) return;
    final ok = await (api ?? AuthApiService()).registerDeviceToken(token);
    if (ok) _sentTokenFor = key;
  }

  /// Menghubungkan repository aplikasi agar pesan masuk bisa disinkronkan
  /// ke halaman Notifikasi serta divalidasi sebelum navigasi detail.
  void attachRepositories({
    NotificationRepository? notificationRepo,
    FoodListingRepository? foodRepo,
    ClaimRepository? claimRepo,
  }) {
    _notificationRepo = notificationRepo;
    _foodRepo = foodRepo;
    _claimRepo = claimRepo;
  }

  /// Inisialisasi izin, registrasi FID, dan listener pesan FCM.
  Future<void> init() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      statusNote.value = 'FID & Push Notification Modul 3 hanya berjalan di Android (HP/Emulator).';
      debugPrint('ℹ️ ${statusNote.value}');
      return;
    }

    try {
      await _requestPermission();
      _listenRegistration();
      await _messaging.register();
      _listenMessages();
      await _captureInitialMessage();
    } catch (e) {
      statusNote.value = 'Gagal menghubungkan FCM: $e';
      debugPrint('⚠️ ${statusNote.value}');
    }
  }

  Future<void> _requestPermission() async {
    final settings = await _messaging.requestPermission();
    authorizationStatus.value = settings.authorizationStatus;
    debugPrint('Status izin: ${settings.authorizationStatus}');
  }

  /// Berlangganan `onRegistered` sebelum memanggil `register()` agar FID tidak terlewat.
  void _listenRegistration() {
    _registrationSubscription?.cancel();
    _registrationSubscription = _messaging.onRegistered.listen(
      (String id) {
        installationId.value = id;
        syncDeviceToken();
        debugPrint('Firebase Installation ID: $id');
      },
      onError: (Object error) {
        debugPrint('Gagal registrasi ke FCM: $error');
      },
    );
  }

  void _listenMessages() {
    _foregroundSubscription?.cancel();
    _foregroundSubscription = FirebaseMessaging.onMessage.listen((
      RemoteMessage message,
    ) {
      debugPrint('Pesan foreground: ${message.messageId}');
      debugPrint('Data pesan: ${message.data}');
      _saveToInAppNotifications(message);
      _showInAppBanner(message);
    });

    _openedAppSubscription?.cancel();
    _openedAppSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      _handleMessageTap,
    );
  }

  Future<void> _captureInitialMessage() async {
    final RemoteMessage? initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _pendingInitialMessage = initialMessage;
    }
  }

  /// Menjalankan navigasi untuk notifikasi yang membuka aplikasi dari keadaan tertutup.
  /// Dipanggil setelah `MainShell` ter-mount agar `navigatorKey` dan splash tidak menimpa rute.
  Future<void> handlePendingInitialMessage() async {
    final message = _pendingInitialMessage;
    if (message == null) return;
    _pendingInitialMessage = null;
    await _handleMessageTap(message);
  }

  void _saveToInAppNotifications(RemoteMessage message) {
    final repo = _notificationRepo;
    if (repo == null) return;

    final typeRaw = message.data['type']?.toString() ?? '';
    final appType = switch (typeRaw) {
      'NEW_DONATION' ||
      'detail' ||
      'new_listing' => AppNotificationType.newListing,
      'PICKUP_REMINDER_30M' || 'reminder' => AppNotificationType.reminder,
      _ => AppNotificationType.claimStatus,
    };

    final refId =
        message.data['donationId']?.toString() ??
        message.data['claimId']?.toString() ??
        message.data['itemId']?.toString();

    repo.add(
      AppNotification(
        id: message.messageId ?? 'fcm-${DateTime.now().microsecondsSinceEpoch}',
        type: appType,
        title: message.notification?.title ?? 'Notifikasi BagiRasa',
        body: message.notification?.body ?? '',
        createdAt: DateTime.now(),
        isRead: false,
        refId: refId,
      ),
    );
  }

  void _showInAppBanner(RemoteMessage message) {
    final overlayContext = navigatorKey.currentState?.overlay?.context;
    if (overlayContext == null) return;

    final title = message.notification?.title ?? 'Notifikasi baru';
    final body = message.notification?.body;
    final text = (body != null && body.isNotEmpty) ? '$title — $body' : title;
    final hasTarget = _extractTarget(message) != null;

    AppSnackBar.show(
      overlayContext,
      AppSnackBar.create(
        content: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
        duration: const Duration(seconds: 6),
        action: !hasTarget
            ? null
            : SnackBarAction(
                label: 'Lihat',
                onPressed: () => _handleMessageTap(message),
              ),
      ),
    );
  }

  ({String kind, String id})? _extractTarget(RemoteMessage message) {
    final type = message.data['type']?.toString();
    final donationId =
        message.data['donationId']?.toString() ??
        message.data['itemId']?.toString();
    final claimId = message.data['claimId']?.toString();

    if ((type == 'NEW_DONATION' || type == 'new_listing' || type == 'detail') &&
        donationId != null &&
        donationId.isNotEmpty) {
      return (kind: 'donation', id: donationId);
    }

    if ((type == 'CLAIM_STATUS_UPDATE' ||
            type == 'PICKUP_REMINDER_30M' ||
            type == 'claim' ||
            type == 'reminder') &&
        claimId != null &&
        claimId.isNotEmpty) {
      return (kind: 'claim', id: claimId);
    }

    if (donationId != null && donationId.isNotEmpty) {
      return (kind: 'donation', id: donationId);
    }
    if (claimId != null && claimId.isNotEmpty) {
      return (kind: 'claim', id: claimId);
    }

    return null;
  }

  Future<void> _handleMessageTap(RemoteMessage message) async {
    final target = _extractTarget(message);
    if (target == null) {
      debugPrint('Notifikasi tanpa data navigasi: ${message.data}');
      return;
    }

    final nav = navigatorKey.currentState;
    if (nav == null) return;

    if (target.kind == 'donation') {
      if (_foodRepo != null && _foodRepo!.getById(target.id) == null) {
        await _foodRepo!.fetchFromApi();
      }
      if (_foodRepo != null && _foodRepo!.getById(target.id) == null) {
        _showNotFoundToast('Donasi tidak ditemukan atau sudah berakhir');
        return;
      }
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => ListingDetailScreen(
            listingId: target.id,
            showOwnerActions: false,
          ),
        ),
      );
      return;
    }

    if (target.kind == 'claim') {
      if (_claimRepo != null && _claimRepo!.getById(target.id) == null) {
        await _claimRepo!.syncFromBackend();
      }
      if (_claimRepo != null && _claimRepo!.getById(target.id) == null) {
        _showNotFoundToast('Data klaim tidak ditemukan');
        return;
      }
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => ClaimDetailScreen(claimId: target.id),
        ),
      );
    }
  }

  void _showNotFoundToast(String message) {
    final overlayContext = navigatorKey.currentState?.overlay?.context;
    if (overlayContext == null) return;
    AppSnackBar.show(
      overlayContext,
      AppSnackBar.create(content: Text(message), tone: AppSnackBarTone.error),
    );
  }

  void dispose() {
    _registrationSubscription?.cancel();
    _foregroundSubscription?.cancel();
    _openedAppSubscription?.cancel();
    installationId.dispose();
    authorizationStatus.dispose();
    statusNote.dispose();
  }
}
