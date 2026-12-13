import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../donasi/data/food_listing.dart';
import '../../donasi/data/food_listing_repository.dart';
import '../../lokasi/data/pickup_point.dart';
import '../../lokasi/data/pickup_point_repository.dart';
import '../data/claim.dart';
import '../data/claim_repository.dart';


class ClaimDetailController extends ChangeNotifier {
  ClaimDetailController({
    required this.claimId,
    required this.claimRepository,
    required this.foodRepository,
    required this.pickupPointRepository,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _now = _clock();
    claimRepository.addListener(_onRepositoryChanged);
    foodRepository.addListener(_onRepositoryChanged);

    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      _now = _clock();
      notifyListeners();
    });
  }

  final String claimId;
  final ClaimRepository claimRepository;
  final FoodListingRepository foodRepository;
  final PickupPointRepository pickupPointRepository;
  final DateTime Function() _clock;

  Timer? _timer;
  late DateTime _now;
  ClaimStatus? _simulatedStatus;

  DateTime get now => _now;
  ClaimStatus? get simulatedStatus => _simulatedStatus;

  
  Claim? get claim => claimRepository.getById(claimId);

  
  FoodListing? get listing {
    final c = claim;
    if (c == null) return null;
    return foodRepository.getById(c.listingId);
  }

  
  PickupPoint? get pickupPoint {
    final l = listing;
    if (l == null) return null;
    return pickupPointRepository.getById(l.pickupPointId);
  }

  
  int? get queuePosition {
    final c = claim;
    if (c == null) return null;
    return claimRepository.queuePosition(c.id);
  }

  
  ClaimStatus get effectiveStatus =>
      _simulatedStatus ?? (claim?.status ?? ClaimStatus.menunggu);

  
  String? get claimCode => claim?.code;

  
  void setSimulatedStatus(ClaimStatus? status) {
    if (_simulatedStatus == status) {
      _simulatedStatus = null;
    } else {
      _simulatedStatus = status;
    }
    notifyListeners();
  }

  void _onRepositoryChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    claimRepository.removeListener(_onRepositoryChanged);
    foodRepository.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}
