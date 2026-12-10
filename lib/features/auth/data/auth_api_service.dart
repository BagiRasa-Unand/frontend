import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';

/// User + tokens returned by /auth/login and /auth/register.
class AuthResult {
  const AuthResult({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.role,
    required this.accessToken,
    this.refreshToken,
  });

  final String userId;
  final String fullName;
  final String email;
  final String role;
  final String accessToken;
  final String? refreshToken;
}

/// Thrown with a message that can be shown to the user as is.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthApiService {
  AuthApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<AuthResult> login({required String email, required String password}) {
    return _post('/auth/login', {'email': email, 'password': password});
  }

  /// [role] is the backend enum: PENERIMA (mahasiswa) or DONATUR.
  Future<AuthResult> register({
    required String fullName,
    required String email,
    required String password,
    required String role,
    String? phone,
  }) {
    return _post('/auth/register', {
      'fullName': fullName,
      'email': email,
      'password': password,
      'role': role,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    });
  }

  /// POST /auth/device-token so the backend can push to this device.
  Future<bool> registerDeviceToken(String fcmToken, {String platform = 'android'}) async {
    try {
      final res = await _client
          .post(
            Uri.parse('${ApiConfig.baseUrl}/auth/device-token'),
            headers: ApiConfig.headers(json: true),
            body: jsonEncode({'fcmToken': fcmToken, 'platform': platform}),
          )
          .timeout(ApiConfig.timeout);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<AuthResult> _post(String path, Map<String, dynamic> body) async {
    final http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('${ApiConfig.baseUrl}$path'),
            headers: ApiConfig.headers(json: true),
            body: jsonEncode(body),
          )
          .timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const AuthException('Server tidak merespons. Coba lagi sebentar lagi.');
    } catch (_) {
      throw const AuthException('Tidak bisa terhubung ke server. Periksa koneksimu.');
    }

    Map<String, dynamic>? json;
    try {
      json = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      json = null;
    }

    if (res.statusCode < 200 || res.statusCode >= 300 || json?['success'] != true) {
      final message = json?['message']?.toString();
      throw AuthException(
        message != null && message.isNotEmpty
            ? message
            : 'Terjadi kesalahan (${res.statusCode}). Coba lagi.',
      );
    }

    final data = json!['data'] as Map<String, dynamic>? ?? const {};
    final user = data['user'] as Map<String, dynamic>? ?? const {};
    final token = data['accessToken']?.toString();
    final id = user['id']?.toString();
    if (token == null || id == null) {
      throw const AuthException('Respons server tidak lengkap. Coba lagi.');
    }
    return AuthResult(
      userId: id,
      fullName: user['full_name']?.toString() ?? user['fullName']?.toString() ?? '',
      email: user['email']?.toString() ?? '',
      role: user['role']?.toString() ?? 'PENERIMA',
      accessToken: token,
      refreshToken: data['refreshToken']?.toString(),
    );
  }
}
