import '../../../core/app_session.dart';
import 'auth_api_service.dart';

/// Offline stand-in for the auth endpoints, used while [kDemoAuth] is on so
/// the app can be tried without the backend and PostgreSQL. Every demo
/// account uses the development user id, so the app's sample data (created
/// for that id) shows up after login.
class DemoAuthApiService extends AuthApiService {
  DemoAuthApiService();

  static const password = 'demo1234';

  /// email → (name, roles). The first role is the main one.
  static const accounts = {
    'mahasiswa@bagirasa.com': ('Ahmad Fadillah', ['PENERIMA']),
    'donatur@bagirasa.com': ('Warung Bu Siti', ['DONATUR']),
    'dual@bagirasa.com': ('Rina Pratiwi', ['PENERIMA', 'DONATUR']),
  };

  final Map<String, (String, List<String>)> _registered = {};

  AuthResult _result(
    String email,
    String name,
    List<String> roles,
    String role,
  ) => AuthResult(
    userId: AppSession.devUserId,
    fullName: name,
    email: email,
    role: role,
    roles: roles,
    accessToken: 'demo-token-$role',
  );

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
    String? role,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final account = accounts[email] ?? _registered[email];
    if (account == null ||
        password != DemoAuthApiService.password &&
            !_registered.containsKey(email)) {
      throw const AuthException('Email atau password tidak valid.');
    }
    final (name, roles) = account;
    return _result(email, name, roles, role ?? roles.first);
  }

  @override
  Future<AuthResult> register({
    required String fullName,
    required String email,
    required String password,
    required List<String> roles,
    String? phone,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (accounts.containsKey(email) || _registered.containsKey(email)) {
      throw const AuthException(
        'Email sudah terdaftar. Silakan gunakan email lain atau login.',
      );
    }
    _registered[email] = (fullName, roles);
    return _result(email, fullName, roles, roles.first);
  }

  @override
  Future<AuthResult> switchRole(String role, {String? accessToken}) async {
    final s = AppSession.instance;
    final roles = s.roles.length > 1
        ? s.roles
        : (accounts['dual@bagirasa.com']!.$2);
    return _result(s.email, s.fullName, roles, role);
  }

  @override
  Future<bool> registerDeviceToken(
    String fcmToken, {
    String platform = 'android',
  }) async => false;
}
