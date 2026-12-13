import 'package:flutter/foundation.dart';

import '../data/pickup_point.dart';
import '../data/pickup_point_repository.dart';





class PickupPointListNotifier extends ChangeNotifier {
  PickupPointListNotifier(this._repo) {
    _repo.addListener(_onRepoChanged);
  }

  final PickupPointRepository _repo;

  void _onRepoChanged() => notifyListeners();

  @override
  void dispose() {
    _repo.removeListener(_onRepoChanged);
    super.dispose();
  }

  

  List<PickupPoint> get points => _repo.getAll();

  int get totalPoints => points.length;

  
  int get activePoints =>
      points.where((p) => p.status == PickupPointStatus.aktif).length;

  int get totalActiveListings =>
      points.fold(0, (sum, p) => sum + p.activeListingCount);

  

  void toggleStatus(String id) {
    final point = _repo.getById(id);
    if (point == null) return;
    final next = point.status == PickupPointStatus.aktif
        ? PickupPointStatus.tutup
        : PickupPointStatus.aktif;
    _repo.update(point.copyWith(status: next));
  }
}
