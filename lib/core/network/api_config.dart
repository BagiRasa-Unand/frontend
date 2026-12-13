import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

import '../app_session.dart';

class ApiConfig {
  /// URL host backend dari build-time flag:
  /// `flutter build web --dart-define=API_BASE_URL=https://bagirasa-backend.onrender.com`
  static const String _envHost = String.fromEnvironment('API_BASE_URL');

  static String? _customHost;

  /// Override host secara runtime jika ingin menghubungkan ke IP LAN HP tertentu (misal: http://192.168.1.5:5000)
  static void setCustomHost(String host) {
    _customHost = _stripTrailingSlash(host);
  }

  static String _stripTrailingSlash(String value) {
    var result = value.trim();
    while (result.endsWith('/')) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }

  /// Host server tanpa path '/api/v1' (contoh: https://bagirasa-backend.onrender.com atau http://localhost:5000)
  static String get host {
    if (_customHost != null && _customHost!.isNotEmpty) {
      return _customHost!;
    }
    if (_envHost.isNotEmpty) {
      return _stripTrailingSlash(_envHost);
    }
    if (kIsWeb) {
      return 'http://localhost:5000';
    }
    try {
      if (Platform.isAndroid) {
        // IP Wi-Fi laptop saat ini agar HP fisik terhubung tanpa bergantung pada adb reverse
        return 'http://192.168.100.251:5000';
      }
    } catch (_) {}
    return 'http://localhost:5000';
  }

  /// Base URL API Backend BagiRasa
  static String get baseUrl => '$host/api/v1';

  /// Helper untuk mengubah relative URL gambar (misal: /uploads/donations/foto.jpg) menjadi URL lengkap
  static String? resolveImageUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('http://') ||
        url.startsWith('https://') ||
        url.startsWith('assets/')) {
      return url;
    }
    if (url.startsWith('/')) {
      return '$host$url';
    }
    return '$host/$url';
  }

  /// Request headers with the signed-in user's bearer token, when any.
  static Map<String, String> headers({bool json = false}) {
    final token = AppSession.instance.accessToken;
    return {
      if (json) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  /// Timeout lebih panjang saat terhubung ke backend cloud (Render free cold-start).
  static Duration get timeout => _envHost.isNotEmpty
      ? const Duration(seconds: 45)
      : const Duration(seconds: 6);
}
