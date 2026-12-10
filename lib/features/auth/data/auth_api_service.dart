import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';

/// Existing account summary returned by GET /auth/check-email.
class ExistingAccountInfo {
  const ExistingAccountInfo({
    required this.fullName,
    required this.phone,
    required this.roles,
  });

  final String fullName;
  final String phone;
  final List<String> roles;
}

/// User + tokens returned by /auth/login and /auth/register.
class AuthResult {
  const AuthResult({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.role,
    this.roles = const [],
    required this.accessToken,
    this.refreshToken,
    this.multiAccount = false,
  });

  final String userId;
  final String fullName;
  final String email;

  /// Active role of this session.
  final String role;

  /// Every role the account has (one or two).
  final List<String> roles;
  final String accessToken;
  final String? refreshToken;

  /// True when multiple separate accounts share the same email & password.
  final bool multiAccount;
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

  /// [role] picks the active role for an account that has two.
  Future<AuthResult> login({
    required String email,
    required String password,
    String? role,
  }) {
    return _post('/auth/login', {
      'email': email,
      'password': password,
      'role': ?role,
    });
  }

  /// [roles] holds one or both backend roles: PENERIMA (mahasiswa), DONATUR.
  Future<AuthResult> register({
    required String fullName,
    required String email,
    required String password,
    required List<String> roles,
    String? phone,
  }) {
    return _post('/auth/register', {
      'fullName': fullName,
      'email': email,
      'password': password,
      'roles': roles,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    });
  }

  /// GET /auth/check-email?email=...: returns existing profile info for
  /// auto-filling registration when adding a second role to the same email.
  Future<ExistingAccountInfo?> checkEmail(String email) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/auth/check-email')
          .replace(queryParameters: {'email': email.trim().toLowerCase()});
      final res = await _client
          .get(uri, headers: ApiConfig.headers())
          .timeout(ApiConfig.timeout);
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final data = json['data'] as Map<String, dynamic>?;
      if (data == null || data['exists'] != true) return null;
      final rawRoles = data['roles'];
      final roles = rawRoles is List
          ? rawRoles.map((r) => r.toString()).toList()
          : const <String>[];
      return ExistingAccountInfo(
        fullName: data['fullName']?.toString() ?? '',
        phone: data['phone']?.toString() ?? '',
        roles: roles,
      );
    } catch (_) {
      return null;
    }
  }

  /// POST /auth/switch-role: new tokens for another role of the same account.
  /// [accessToken] overrides the saved session (used right after login,
  /// before the session is stored).
  Future<AuthResult> switchRole(String role, {String? accessToken}) {
    return _post('/auth/switch-role', {'role': role}, accessToken: accessToken);
  }

  /// POST /auth/device-token so the backend can push to this device.
  Future<bool> registerDeviceToken(
    String fcmToken, {
    String platform = 'android',
  }) async {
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

  Future<AuthResult> _post(
    String path,
    Map<String, dynamic> body, {
    String? accessToken,
  }) async {
    final headers = ApiConfig.headers(json: true);
    if (accessToken != null) headers['Authorization'] = 'Bearer $accessToken';
    final http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('${ApiConfig.baseUrl}$path'),
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const AuthException(
        'Server tidak merespons. Coba lagi sebentar lagi.',
      );
    } catch (_) {
      throw const AuthException(
        'Tidak bisa terhubung ke server. Periksa koneksimu.',
      );
    }

    Map<String, dynamic>? json;
    try {
      json = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      json = null;
    }

    if (res.statusCode < 200 ||
        res.statusCode >= 300 ||
        json?['success'] != true) {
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
    final role = user['role']?.toString() ?? 'PENERIMA';
    final rawRoles = user['roles'];
    final List<String> roles;
    if (rawRoles is List) {
      roles = rawRoles.map((r) => r.toString()).toList();
    } else if (rawRoles is String && rawRoles.isNotEmpty) {
      final parsed = rawRoles
          .replaceAll(RegExp(r'^\{|\}$'), '')
          .split(',')
          .map((r) => r.trim())
          .where((r) => r.isNotEmpty)
          .toList();
      roles = parsed.isEmpty ? [role] : parsed;
    } else {
      roles = [role];
    }
    return AuthResult(
      userId: id,
      fullName:
          user['full_name']?.toString() ?? user['fullName']?.toString() ?? '',
      email: user['email']?.toString() ?? '',
      role: role,
      roles: roles,
      accessToken: token,
      refreshToken: data['refreshToken']?.toString(),
      multiAccount: data['multiAccount'] == true,
    );
  }
}
