import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import 'location_platform.dart';


enum LocationStatus { granted, denied, deniedForever, serviceDisabled }





class LocationService extends ChangeNotifier {
  LocationService([LocationPlatform? platform])
    : _platform = platform ?? const GeolocatorLocationPlatform();

  final LocationPlatform _platform;

  LocationStatus _status = LocationStatus.denied;
  LocationStatus get status => _status;

  LatLng? _lastKnown;
  LatLng? get lastKnown => _lastKnown;

  
  
  
  
  Future<LocationStatus> checkStatus() async {
    try {
      final serviceEnabled = await _platform.isServiceEnabled();
      if (!serviceEnabled) {
        _status = LocationStatus.serviceDisabled;
        notifyListeners();
        return _status;
      }

      final permission = await _platform.checkPermission();
      _status = _mapPermission(permission);
      notifyListeners();
      return _status;
    } catch (_) {
      _status = LocationStatus.denied;
      notifyListeners();
      return _status;
    }
  }

  
  
  
  Future<LocationStatus> requestPermission() async {
    try {
      final serviceEnabled = await _platform.isServiceEnabled();
      if (!serviceEnabled) {
        _status = LocationStatus.serviceDisabled;
        notifyListeners();
        return _status;
      }

      final permission = await _platform.requestPermission();
      _status = _mapPermission(permission);
      notifyListeners();
      return _status;
    } catch (_) {
      _status = LocationStatus.denied;
      notifyListeners();
      return _status;
    }
  }

  
  
  
  
  
  Future<LatLng?> getCurrentLatLng() async {
    if (_status != LocationStatus.granted) {
      return null;
    }

    try {
      final position = await _platform.getCurrentLatLng().timeout(
        const Duration(seconds: 10),
      );

      if (position != null) {
        _lastKnown = position;
        notifyListeners();
      }
      return position;
    } catch (_) {
      return null;
    }
  }

  
  Future<bool> openLocationSettings() async {
    return _platform.openLocationSettings();
  }

  
  Future<bool> openAppSettings() async {
    return _platform.openAppSettings();
  }

  
  
  
  static double distanceMeters(LatLng a, LatLng b) {
    const Distance distance = Distance();
    return distance.as(LengthUnit.Meter, a, b);
  }

  LocationStatus _mapPermission(LocationPermission permission) {
    switch (permission) {
      case LocationPermission.always:
      case LocationPermission.whileInUse:
        return LocationStatus.granted;
      case LocationPermission.deniedForever:
        return LocationStatus.deniedForever;
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        return LocationStatus.denied;
    }
  }
}
