import 'package:flutter/foundation.dart';

import '../../../core/app_session.dart';
import '../data/auth_api_service.dart';

enum AccountRole { mahasiswa, donatur }

/// Shared state for the login and register forms: field errors, the
/// server's message and the submit spinner. Saves the session on success.
class AuthController extends ChangeNotifier {
  AuthController({AuthApiService? api, AppSession? session})
      : _api = api ?? AuthApiService(),
        _session = session ?? AppSession.instance;

  final AuthApiService _api;
  final AppSession _session;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static const int minPasswordLength = 8;

  bool _submitting = false;
  String? _serverError;
  Map<String, String> _fieldErrors = const {};
  AccountRole _role = AccountRole.mahasiswa;

  bool get isSubmitting => _submitting;
  String? get serverError => _serverError;
  AccountRole get role => _role;
  String? errorFor(String field) => _fieldErrors[field];

  void setRole(AccountRole role) {
    _role = role;
    notifyListeners();
  }

  /// Clears a field's error as soon as the user edits it.
  void clearError(String field) {
    if (!_fieldErrors.containsKey(field) && _serverError == null) return;
    _fieldErrors = Map.of(_fieldErrors)..remove(field);
    _serverError = null;
    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) async {
    // The backend matches emails exactly, so always send them lower-cased.
    final e = email.trim().toLowerCase();
    final errors = <String, String>{
      if (e.isEmpty)
        'email': 'Masukkan email'
      else if (!_emailPattern.hasMatch(e))
        'email': 'Format email belum benar',
      if (password.isEmpty) 'password': 'Masukkan kata sandi',
    };
    return _submit(errors, () => _api.login(email: e, password: password));
  }

  /// Register is three steps: 0 role, 1 identity, 2 password.
  static const int registerSteps = 3;

  Map<String, String> _identityErrors(String name, String email, String phone) => {
        if (name.isEmpty)
          'name': _role == AccountRole.donatur
              ? 'Masukkan nama usaha atau nama kamu'
              : 'Masukkan nama lengkap',
        if (email.isEmpty)
          'email': 'Masukkan email'
        else if (!_emailPattern.hasMatch(email))
          'email': 'Format email belum benar',
        if (phone.isNotEmpty && !RegExp(r'^\+?[0-9]{9,15}$').hasMatch(phone))
          'phone': 'Nomor HP 9–15 angka',
      };

  Map<String, String> _passwordErrors(String password) => {
        if (password.length < minPasswordLength)
          'password': 'Minimal $minPasswordLength karakter',
      };

  /// Validates the identity step before moving on. True when it is valid.
  bool validateIdentity({
    required String fullName,
    required String email,
    required String phone,
  }) {
    _fieldErrors = _identityErrors(
      fullName.trim(),
      email.trim().toLowerCase(),
      phone.trim().replaceAll(' ', ''),
    );
    _serverError = null;
    notifyListeners();
    return _fieldErrors.isEmpty;
  }

  /// The register step that holds the first field error, if any.
  int? get firstErrorStep {
    if (_fieldErrors.keys.any((k) => k == 'name' || k == 'email' || k == 'phone')) {
      return 1;
    }
    if (_fieldErrors.containsKey('password')) return 2;
    return null;
  }

  /// 0 (empty) to 3 (strong): length, letters and digits mixed, and upper
  /// case or symbols each add a point once the minimum length is met.
  static int passwordStrength(String password) {
    if (password.isEmpty) return 0;
    if (!meetsMinLength(password)) return 1;
    var score = 1;
    if (mixesLettersAndDigits(password)) score++;
    if (hasUpperOrSymbol(password) && password.length >= 10) score++;
    return score.clamp(0, 3);
  }

  static bool meetsMinLength(String password) => password.length >= minPasswordLength;

  static bool mixesLettersAndDigits(String password) =>
      RegExp(r'[A-Za-z]').hasMatch(password) && RegExp(r'[0-9]').hasMatch(password);

  static bool hasUpperOrSymbol(String password) =>
      RegExp(r'[A-Z]').hasMatch(password) || RegExp(r'[^A-Za-z0-9]').hasMatch(password);

  Future<bool> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final name = fullName.trim();
    // The backend matches emails exactly, so always send them lower-cased.
    final e = email.trim().toLowerCase();
    final p = phone.trim().replaceAll(' ', '');
    final errors = {..._identityErrors(name, e, p), ..._passwordErrors(password)};
    return _submit(
      errors,
      () => _api.register(
        fullName: name,
        email: e,
        password: password,
        phone: p,
        role: _role == AccountRole.donatur ? 'DONATUR' : 'PENERIMA',
      ),
    );
  }

  Future<bool> _submit(
    Map<String, String> errors,
    Future<AuthResult> Function() call,
  ) async {
    _fieldErrors = errors;
    _serverError = null;
    if (errors.isNotEmpty) {
      notifyListeners();
      return false;
    }
    _submitting = true;
    notifyListeners();
    try {
      final r = await call();
      await _session.signIn(
        userId: r.userId,
        fullName: r.fullName,
        email: r.email,
        role: r.role,
        accessToken: r.accessToken,
        refreshToken: r.refreshToken,
      );
      return true;
    } on AuthException catch (err) {
      _serverError = err.message;
      return false;
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }
}
