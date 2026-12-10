import 'package:flutter/foundation.dart';

import '../../../core/app_session.dart';
import 'app_notification.dart';
import 'notification_api_service.dart';

class NotificationRepository extends ChangeNotifier {
  NotificationRepository({NotificationApiService? apiService})
    : _apiService = apiService ?? NotificationApiService(),
      _items = _seed(DateTime.now()) {
    fetchFromApi();
  }

  final NotificationApiService _apiService;
  List<AppNotification> _items;
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  /// Server notification ids already seen, to spot new ones on a refresh.
  Set<String>? _knownServerIds;
  String? _loadedForUserId;

  /// Called with unread notifications that arrived since the last refresh
  /// (not on the first load), e.g. to show a banner for a new donation.
  void Function(List<AppNotification>)? onNewFromServer;

  /// Memuat notifikasi dari PostgreSQL backend.
  /// [silent] skips the loading state, for background refreshes.
  Future<void> fetchFromApi({bool silent = false}) async {
    final activeUserId = AppSession.instance.isSignedIn
        ? AppSession.instance.userId
        : null;
    if (_loadedForUserId != activeUserId) {
      _loadedForUserId = activeUserId;
      _knownServerIds = null;
      if (activeUserId != null) {
        _items = [];
      }
    }

    if (!silent) {
      _isLoading = true;
      notifyListeners();
    }

    try {
      final backendList = await _apiService.getNotifications();
      if (backendList != null) {
        final known = _knownServerIds;
        final fresh = known == null
            ? const <AppNotification>[]
            : backendList
                  .where((n) => !n.isRead && !known.contains(n.id))
                  .toList();
        _knownServerIds = {...?known, ...backendList.map((n) => n.id)};
        _items = backendList;
        notifyListeners();
        if (fresh.isNotEmpty) onNewFromServer?.call(fresh);
      }
    } catch (e) {
      debugPrint('[NotificationRepository] Fetch error: $e');
    } finally {
      if (!silent) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  List<AppNotification> getAll() => List.unmodifiable(_items);

  int get unreadCount => _items.where((item) => !item.isRead).length;

  void add(AppNotification notification) {
    _items.insert(0, notification);
    notifyListeners();
  }

  void markRead(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1 || _items[index].isRead) return;
    _items[index] = _items[index].copyWith(isRead: true);
    notifyListeners();

    _apiService.markAsRead(id);
  }

  void markAllRead() {
    var changed = false;
    for (var index = 0; index < _items.length; index++) {
      if (!_items[index].isRead) {
        _items[index] = _items[index].copyWith(isRead: true);
        _apiService.markAsRead(_items[index].id);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  static List<AppNotification> _seed(DateTime now) {
    return [
      AppNotification(
        id: 'notification-001',
        type: AppNotificationType.newListing,
        title: 'Listing baru: Nasi Kotak di Kantin Sisfo',
        body: 'Kantin Sisfo baru saja membagikan 15 porsi Nasi Kotak Ayam.',
        createdAt: now.subtract(const Duration(minutes: 5)),
        isRead: false,
        refId: 'food-001',
      ),
      AppNotification(
        id: 'notification-002',
        type: AppNotificationType.claimStatus,
        title: 'Klaim berhasil dikonfirmasi!',
        body: 'Kode klaimmu #BGR-9482 telah siap diambil di Kantin Rektorat.',
        createdAt: now.subtract(const Duration(minutes: 18)),
        isRead: false,
      ),
    ];
  }
}
