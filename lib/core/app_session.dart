import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';





class AppSession extends ChangeNotifier {
  AppSession._();

  static final AppSession instance = AppSession._();

  static const String devUserId = 'a0000000-0000-0000-0000-000000000001';
  static const String devUserName = 'Warung Bu Siti';

  static const _kUserId = 'session.userId';
  static const _kName = 'session.fullName';
  static const _kEmail = 'session.email';
  static const _kRole = 'session.role';
  static const _kRoles = 'session.roles';
  static const _kAccess = 'session.accessToken';
  static const _kRefresh = 'session.refreshToken';

  String _userId = devUserId;
  String _fullName = devUserName;
  String _email = '';
  String _role = 'DONATUR';
  List<String> _roles = const ['DONATUR'];
  String? _accessToken;
  String? _refreshToken;

  String get userId => _userId;
  String get fullName => _fullName;
  String get email => _email;

  
  String get role => _role;

  
  
  List<String> get roles => _roles;
  bool get hasMultipleRoles => _roles.length > 1;
  bool get isDonor => _role == 'DONATUR';
  String? get accessToken => _accessToken;
  bool get isSignedIn => _accessToken != null;

  
  Future<bool> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_kAccess);
      final id = prefs.getString(_kUserId);
      if (token == null || id == null) return false;
      _userId = id;
      _fullName = prefs.getString(_kName) ?? '';
      _email = prefs.getString(_kEmail) ?? '';
      _role = prefs.getString(_kRole) ?? 'PENERIMA';
      _roles = prefs.getStringList(_kRoles) ?? [_role];
      _accessToken = token;
      _refreshToken = prefs.getString(_kRefresh);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[AppSession] restore failed: $e');
      return false;
    }
  }

  Future<void> signIn({
    required String userId,
    required String fullName,
    required String email,
    required String role,
    List<String>? roles,
    required String accessToken,
    String? refreshToken,
  }) async {
    _userId = userId;
    _fullName = fullName;
    _email = email;
    _role = role;
    _roles = List.unmodifiable(roles == null || roles.isEmpty ? [role] : roles);
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kUserId, userId);
      await prefs.setString(_kName, fullName);
      await prefs.setString(_kEmail, email);
      await prefs.setString(_kRole, role);
      await prefs.setStringList(_kRoles, _roles);
      await prefs.setString(_kAccess, accessToken);
      if (refreshToken != null) await prefs.setString(_kRefresh, refreshToken);
    } catch (e) {
      debugPrint('[AppSession] save failed: $e');
    }
  }

  Future<void> signOut() async {
    _userId = devUserId;
    _fullName = devUserName;
    _email = '';
    _role = 'DONATUR';
    _roles = const ['DONATUR'];
    _accessToken = null;
    _refreshToken = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in [
        _kUserId,
        _kName,
        _kEmail,
        _kRole,
        _kRoles,
        _kAccess,
        _kRefresh,
      ]) {
        await prefs.remove(key);
      }
    } catch (e) {
      debugPrint('[AppSession] clear failed: $e');
    }
  }

  
  String? get refreshToken => _refreshToken;
}


String get kCurrentUserId => AppSession.instance.userId;
String get kCurrentUserName => AppSession.instance.fullName;
bool get kIsDonor => AppSession.instance.isDonor;

const bool kShowDemoControls = false;


String roleLabel(String role) => switch (role) {
  'DONATUR' => 'Donatur',
  'RELAWAN' => 'Relawan',
  'ADMIN' => 'Admin',
  _ => 'Mahasiswa',
};






const bool kDemoAuth = false;





const bool kBypassAuth = false;
