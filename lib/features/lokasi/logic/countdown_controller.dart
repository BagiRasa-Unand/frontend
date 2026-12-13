import 'dart:async';

import 'package:flutter/foundation.dart';


enum CountdownLevel {
  
  normal,

  
  warning,

  
  critical,

  
  expired,
}









class CountdownController extends ChangeNotifier {
  CountdownController({
    required DateTime pickupDeadline,
    this._totalWindow = const Duration(minutes: 30),
    DateTime Function()? nowProvider,
    bool autoStartTimer = true,
  }) : _deadline = pickupDeadline,
       _nowProvider = nowProvider ?? DateTime.now {
    if (autoStartTimer) {
      _startTimer();
    }
  }

  DateTime _deadline;
  Duration _totalWindow;
  final DateTime Function() _nowProvider;
  Timer? _timer;
  bool _isDisposed = false;

  
  DateTime get deadline => _deadline;

  
  Duration get totalWindow => _totalWindow;

  
  DateTime get now => _nowProvider();

  
  Duration get rawRemaining => _deadline.difference(_nowProvider());

  
  Duration get remaining {
    final raw = rawRemaining;
    return raw > Duration.zero ? raw : Duration.zero;
  }

  
  
  
  
  
  CountdownLevel get level {
    final raw = rawRemaining;
    if (raw <= Duration.zero) {
      return CountdownLevel.expired;
    }
    if (raw < const Duration(minutes: 3)) {
      return CountdownLevel.critical;
    }
    if (raw <= const Duration(minutes: 10)) {
      return CountdownLevel.warning;
    }
    return CountdownLevel.normal;
  }

  
  
  double get progress {
    if (_totalWindow.inMilliseconds <= 0) return 0.0;
    final rem = rawRemaining;
    if (rem <= Duration.zero) return 0.0;
    final ratio = rem.inMilliseconds / _totalWindow.inMilliseconds;
    return ratio.clamp(0.0, 1.0);
  }

  
  
  String get formattedTimer {
    final rem = remaining;
    final hours = rem.inHours.toString().padLeft(2, '0');
    final minutes = (rem.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (rem.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  
  String get statusMessage {
    return switch (level) {
      CountdownLevel.normal => 'Masih ada waktu',
      CountdownLevel.warning => 'Segera berangkat, kurang dari 10 menit',
      CountdownLevel.critical => 'Kurang dari 3 menit, cepat ke lokasi',
      CountdownLevel.expired => 'Waktu habis, klaim ini hangus',
    };
  }

  
  void resetDeadline(DateTime newDeadline, {Duration? newTotalWindow}) {
    _deadline = newDeadline;
    if (newTotalWindow != null) {
      _totalWindow = newTotalWindow;
    }
    notifyListeners();
  }

  
  void setRemaining(Duration rem, {Duration? newTotalWindow}) {
    _deadline = _nowProvider().add(rem);
    if (newTotalWindow != null) {
      _totalWindow = newTotalWindow;
    }
    notifyListeners();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isDisposed) return;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}
