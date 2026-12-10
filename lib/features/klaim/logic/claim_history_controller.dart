import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/app_session.dart';
import '../../donasi/data/food_listing.dart';
import '../../donasi/data/food_listing_repository.dart';
import '../../lokasi/data/pickup_point.dart';
import '../../lokasi/data/pickup_point_repository.dart';
import '../data/claim.dart';
import '../data/claim_repository.dart';

enum ClaimHistoryFilter { semua, diterima, ditolak, dibatalkan }

class ClaimHistoryController extends ChangeNotifier {
  ClaimHistoryController({
    required this.claimRepo,
    required this.foodRepo,
    required this.pickupRepo,
  }) {
    claimRepo.addListener(_onRepositoryChanged);
    foodRepo.addListener(_onRepositoryChanged);
    pickupRepo.addListener(_onRepositoryChanged);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      _now = DateTime.now();
      notifyListeners();
    });
  }

  final ClaimRepository claimRepo;
  final FoodListingRepository foodRepo;
  final PickupPointRepository pickupRepo;

  Timer? _timer;
  DateTime _now = DateTime.now();
  ClaimHistoryFilter _filter = ClaimHistoryFilter.semua;

  DateTime get now => _now;
  ClaimHistoryFilter get filter => _filter;

  int get totalSaved => claimRepo.totalAcceptedQuantity(kCurrentUserId);

  /// Levels: 1 = 0–5 portions, 2 = 6–10, 3 = 11–20, then +1 per 10 portions.
  int get level {
    final t = totalSaved;
    if (t < 6) return 1;
    if (t < 11) return 2;
    if (t < 21) return 3;
    return 4 + (t - 21) ~/ 10;
  }

  /// Portions at which the current level starts.
  int get currentLevelStart => _levelStart(level);

  /// Portions needed to reach the next level.
  int get nextLevelTarget => _levelStart(level + 1);

  int get remainingToNextLevel => nextLevelTarget - totalSaved;

  /// 0.0–1.0 progress inside the current level.
  double get levelProgress {
    final span = nextLevelTarget - currentLevelStart;
    return ((totalSaved - currentLevelStart) / span).clamp(0.0, 1.0);
  }

  /// Badge name for a level, shown instead of a bare number:
  /// Pemula (0–5 porsi), Penyelamat (6–10), Pahlawan Pangan (11–20),
  /// then Legenda Pangan, with a star count from 31 portions on.
  static String levelName(int level) => switch (level) {
    1 => 'Pemula',
    2 => 'Penyelamat',
    3 => 'Pahlawan Pangan',
    4 => 'Legenda Pangan',
    _ => 'Legenda Pangan ${'★' * (level - 4)}',
  };

  String get levelTitle => levelName(level);
  String get nextLevelTitle => levelName(level + 1);

  static int _levelStart(int level) => switch (level) {
    1 => 0,
    2 => 6,
    3 => 11,
    _ => 21 + (level - 4) * 10,
  };

  List<Claim> get allClaims => claimRepo.getByClaimant(kCurrentUserId);

  List<Claim> get claims {
    final all = allClaims;
    return switch (_filter) {
      ClaimHistoryFilter.semua => all,
      ClaimHistoryFilter.diterima =>
        all.where((c) => c.status == ClaimStatus.diterima).toList(),
      ClaimHistoryFilter.ditolak =>
        all.where((c) => c.status == ClaimStatus.ditolak).toList(),
      ClaimHistoryFilter.dibatalkan =>
        all.where((c) => c.status == ClaimStatus.dibatalkan).toList(),
    };
  }

  int countFor(ClaimHistoryFilter f) {
    final all = allClaims;
    return switch (f) {
      ClaimHistoryFilter.semua => all.length,
      ClaimHistoryFilter.diterima =>
        all.where((c) => c.status == ClaimStatus.diterima).length,
      ClaimHistoryFilter.ditolak =>
        all.where((c) => c.status == ClaimStatus.ditolak).length,
      ClaimHistoryFilter.dibatalkan =>
        all.where((c) => c.status == ClaimStatus.dibatalkan).length,
    };
  }

  void setFilter(ClaimHistoryFilter f) {
    if (_filter != f) {
      _filter = f;
      notifyListeners();
    }
  }

  FoodListing? getListing(String id) => foodRepo.getById(id);
  PickupPoint? getPickupPoint(String id) => pickupRepo.getById(id);
  int? getQueuePosition(String claimId) => claimRepo.queuePosition(claimId);

  void _onRepositoryChanged() => notifyListeners();

  @override
  void dispose() {
    _timer?.cancel();
    claimRepo.removeListener(_onRepositoryChanged);
    foodRepo.removeListener(_onRepositoryChanged);
    pickupRepo.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}
