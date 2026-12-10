import 'package:flutter/foundation.dart';

import '../../../core/app_session.dart';
import '../data/auth_api_service.dart';
import '../data/demo_auth_api_service.dart';

enum AccountRole {
  mahasiswa('PENERIMA'),
  donatur('DONATUR');

  const AccountRole(this.apiValue);

  /// Backend enum value.
  final String apiValue;
}

enum LoginStep { failed, signedIn, chooseRole }

/// Shared state for the login and register forms: field errors, the
/// server's message and the submit spinner. Saves the session on success.
class AuthController extends ChangeNotifier {
  AuthController({AuthApiService? api, AppSession? session})
    : _api = api ?? (kDemoAuth ? DemoAuthApiService() : AuthApiService()),
      _session = session ?? AppSession.instance;

  final AuthApiService _api;
  final AppSession _session;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static const int minPasswordLength = 8;

  bool _submitting = false;
  String? _serverError;
  Map<String, String> _fieldErrors = const {};
  Set<AccountRole> _roles = {AccountRole.mahasiswa};
  AuthResult? _pendingLogin;
  String? _pendingEmail;
  String? _pendingPassword;
  ExistingAccountInfo? _existingAccount;

  bool get isSubmitting => _submitting;
  String? get serverError => _serverError;
  String? errorFor(String field) => _fieldErrors[field];
  ExistingAccountInfo? get existingAccount => _existingAccount;

  /// Roles picked on the register screen; one or both.
  Set<AccountRole> get roles => Set.unmodifiable(_roles);
  bool hasRole(AccountRole role) => _roles.contains(role);

  /// Only a donor: the name is a business or kitchen name.
  bool get isDonorOnly =>
      _roles.length == 1 && _roles.contains(AccountRole.donatur);

  /// Picking a role card toggles it; the last selected role cannot be removed.
  void toggleRole(AccountRole role) {
    if (_roles.contains(role)) {
      if (_roles.length == 1) return;
      _roles = {..._roles}..remove(role);
    } else {
      _roles = {..._roles, role};
    }
    notifyListeners();
  }

  /// "Mahasiswa", "Donatur" or "Mahasiswa & Donatur".
  String get rolesLabel => AccountRole.values
      .where(_roles.contains)
      .map((r) => roleLabel(r.apiValue))
      .join(' & ');

  /// Clears a field's error as soon as the user edits it.
  void clearError(String field) {
    if (!_fieldErrors.containsKey(field) && _serverError == null) return;
    _fieldErrors = Map.of(_fieldErrors)..remove(field);
    _serverError = null;
    notifyListeners();
  }

  /// Roles to choose from after the password was accepted, for an account
  /// that has two. Null when there is nothing to choose.
  List<String>? get rolesToChoose => _pendingLogin?.roles;

  /// Checks the credentials. Returns [LoginStep.signedIn] for a single-role
  /// account, or [LoginStep.chooseRole] when the user must pick a role next
  /// (see [completeLogin]).
  Future<LoginStep> login({
    required String email,
    required String password,
  }) async {
    // The backend matches emails exactly, so always send them lower-cased.
    final e = email.trim().toLowerCase();
    final errors = <String, String>{
      if (e.isEmpty)
        'email': 'Masukkan email'
      else if (!_emailPattern.hasMatch(e))
        'email': 'Format email belum benar',
      if (password.isEmpty) 'password': 'Masukkan kata sandi',
    };
    _pendingLogin = null;
    _pendingEmail = null;
    _pendingPassword = null;
    final ok = await _submit(
      errors,
      () => _api.login(email: e, password: password),
      save: (r) async {
        if (r.roles.length > 1) {
          _pendingLogin = r;
          _pendingEmail = e;
          _pendingPassword = password;
        } else {
          await _save(r);
        }
      },
    );
    if (!ok) return LoginStep.failed;
    return _pendingLogin == null ? LoginStep.signedIn : LoginStep.chooseRole;
  }

  /// Finishes a two-role login with the role the user picked. The server's
  /// token is for the account's main role; another role needs a new token.
  Future<bool> completeLogin(String role) async {
    final pending = _pendingLogin;
    if (pending == null) return false;
    final ok = await _submit(
      const {},
      () async {
        if (pending.multiAccount &&
            _pendingEmail != null &&
            _pendingPassword != null) {
          return _api.login(
            email: _pendingEmail!,
            password: _pendingPassword!,
            role: role,
          );
        }
        return role == pending.role
            ? pending
            : _api.switchRole(role, accessToken: pending.accessToken);
      },
    );
    if (ok) {
      _pendingLogin = null;
      _pendingEmail = null;
      _pendingPassword = null;
    }
    return ok;
  }

  /// The role sheet was closed without a choice: nothing is signed in.
  void cancelRoleChoice() {
    _pendingLogin = null;
    _pendingEmail = null;
    _pendingPassword = null;
  }

  /// Pindah akun: switches the signed-in session to another of its roles.
  Future<bool> switchRole(String role) =>
      _submit(const {}, () => _api.switchRole(role));

  /// Register is three steps: 0 role, 1 identity, 2 password.
  static const int registerSteps = 3;

  /// Checks if [email] is already registered so Register can auto-fill identity
  /// and reject mismatched edits.
  Future<ExistingAccountInfo?> lookupEmail(String email) async {
    final e = email.trim().toLowerCase();
    if (!_emailPattern.hasMatch(e)) {
      if (_existingAccount != null) {
        _existingAccount = null;
        notifyListeners();
      }
      return null;
    }
    final info = await _api.checkEmail(e);
    _existingAccount = info;
    notifyListeners();
    return info;
  }

  void clearExistingAccount() {
    if (_existingAccount == null) return;
    _existingAccount = null;
    notifyListeners();
  }

  Map<String, String> _identityErrors(
    String name,
    String email,
    String phone,
  ) {
    final errors = <String, String>{
      if (name.isEmpty)
        'name': isDonorOnly
            ? 'Masukkan nama usaha atau nama kamu'
            : 'Masukkan nama lengkap',
      if (email.isEmpty)
        'email': 'Masukkan email'
      else if (!_emailPattern.hasMatch(email))
        'email': 'Format email belum benar',
      if (phone.isNotEmpty && !RegExp(r'^\+?[0-9]{9,15}$').hasMatch(phone))
        'phone': 'Nomor HP 9–15 angka',
    };
    final existing = _existingAccount;
    if (existing != null && errors.isEmpty) {
      if (name != existing.fullName.trim()) {
        errors['name'] =
            'Email sudah terdaftar dengan nama "${existing.fullName}". Data tidak boleh diubah.';
      }
      if (phone != existing.phone.trim()) {
        errors['phone'] = existing.phone.trim().isEmpty
            ? 'Email sudah terdaftar tanpa nomor HP. Kosongkan nomor HP.'
            : 'Email sudah terdaftar dengan nomor HP "${existing.phone}". Data tidak boleh diubah.';
      }
      if (_roles.every((r) => existing.roles.contains(r.apiValue))) {
        errors['email'] =
            'Email ini sudah terdaftar untuk peran yang dipilih. Silakan masuk.';
      }
    }
    return errors;
  }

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
    if (_fieldErrors.keys.any(
      (k) => k == 'name' || k == 'email' || k == 'phone',
    )) {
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

  static bool meetsMinLength(String password) =>
      password.length >= minPasswordLength;

  static bool mixesLettersAndDigits(String password) =>
      RegExp(r'[A-Za-z]').hasMatch(password) &&
      RegExp(r'[0-9]').hasMatch(password);

  static bool hasUpperOrSymbol(String password) =>
      RegExp(r'[A-Z]').hasMatch(password) ||
      RegExp(r'[^A-Za-z0-9]').hasMatch(password);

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
    final errors = {
      ..._identityErrors(name, e, p),
      ..._passwordErrors(password),
    };
    return _submit(
      errors,
      () => _api.register(
        fullName: name,
        email: e,
        password: password,
        phone: p,
        roles: [
          for (final r in AccountRole.values)
            if (_roles.contains(r)) r.apiValue,
        ],
      ),
    );
  }

  Future<void> _save(AuthResult r) => _session.signIn(
    userId: r.userId,
    fullName: r.fullName,
    email: r.email,
    role: r.role,
    roles: r.roles,
    accessToken: r.accessToken,
    refreshToken: r.refreshToken,
  );

  Future<bool> _submit(
    Map<String, String> errors,
    Future<AuthResult> Function() call, {
    Future<void> Function(AuthResult)? save,
  }) async {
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
      await (save ?? _save)(r);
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
