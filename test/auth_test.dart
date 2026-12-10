import 'dart:convert';

import 'package:first_project/core/app_session.dart';
import 'package:first_project/core/network/api_config.dart';
import 'package:first_project/features/auth/data/auth_api_service.dart';
import 'package:first_project/features/auth/logic/auth_controller.dart';
import 'package:first_project/features/auth/presentation/login_screen.dart';
import 'package:first_project/features/auth/presentation/register_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _ok(String role, {List<String>? roles, String token = 'access-abc'}) =>
    http.Response(
      jsonEncode({
        'success': true,
        'message': 'Login berhasil.',
        'data': {
          'user': {
            'id': 'user-42',
            'email': 'sari@unand.ac.id',
            'full_name': 'Sari Wulandari',
            'role': role,
            'roles': roles ?? [role],
          },
          'accessToken': token,
          'refreshToken': 'refresh-xyz',
        },
      }),
      200,
    );

void main() {
  late List<http.Request> requests;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSession.instance.signOut();
    requests = [];
  });

  AuthController controllerWith(http.Response Function(http.Request) handler) {
    final client = MockClient((req) async {
      requests.add(req);
      return handler(req);
    });
    return AuthController(api: AuthApiService(client: client));
  }

  group('AuthController', () {
    test('login validates fields without calling the server', () async {
      final c = controllerWith((_) => _ok('PENERIMA'));
      expect(await c.login(email: 'bukan-email', password: ''), LoginStep.failed);
      expect(c.errorFor('email'), 'Format email belum benar');
      expect(c.errorFor('password'), 'Masukkan kata sandi');
      expect(requests, isEmpty);
    });

    test('successful login saves the session and sends the token afterwards', () async {
      final c = controllerWith((_) => _ok('DONATUR'));
      expect(await c.login(email: ' sari@unand.ac.id ', password: 'rahasia123'),
          LoginStep.signedIn);

      expect(requests.single.url.path, '/api/v1/auth/login');
      expect(jsonDecode(requests.single.body),
          {'email': 'sari@unand.ac.id', 'password': 'rahasia123'});

      expect(kCurrentUserId, 'user-42');
      expect(kCurrentUserName, 'Sari Wulandari');
      expect(kIsDonor, isTrue);
      expect(ApiConfig.headers()['Authorization'], 'Bearer access-abc');

      // Restored on the next launch.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('session.accessToken'), 'access-abc');
    });

    test('server error message is shown as is', () async {
      final c = controllerWith((_) => http.Response(
          jsonEncode({'success': false, 'message': 'Email atau password tidak valid.'}), 401));
      expect(await c.login(email: 'sari@unand.ac.id', password: 'salah'), LoginStep.failed);
      expect(c.serverError, 'Email atau password tidak valid.');
      expect(AppSession.instance.isSignedIn, isFalse);
    });

    test('two-role login waits for a role, then switches with the new token', () async {
      final c = controllerWith((req) => req.url.path.endsWith('/switch-role')
          ? _ok('DONATUR', roles: ['PENERIMA', 'DONATUR'], token: 'donor-token')
          : _ok('PENERIMA', roles: ['PENERIMA', 'DONATUR']));

      expect(await c.login(email: 'rina@unand.ac.id', password: 'rahasia123'),
          LoginStep.chooseRole);
      expect(c.rolesToChoose, ['PENERIMA', 'DONATUR']);
      expect(AppSession.instance.isSignedIn, isFalse); // nothing saved yet

      expect(await c.completeLogin('DONATUR'), isTrue);
      final sw = requests.last;
      expect(sw.url.path, '/api/v1/auth/switch-role');
      expect(sw.headers['Authorization'], 'Bearer access-abc');
      expect(jsonDecode(sw.body), {'role': 'DONATUR'});

      expect(kIsDonor, isTrue);
      expect(AppSession.instance.hasMultipleRoles, isTrue);
      expect(AppSession.instance.accessToken, 'donor-token');
    });

    test('two-role login keeps the main role without another request', () async {
      final c = controllerWith((_) => _ok('PENERIMA', roles: ['PENERIMA', 'DONATUR']));
      await c.login(email: 'rina@unand.ac.id', password: 'rahasia123');
      expect(await c.completeLogin('PENERIMA'), isTrue);
      expect(requests, hasLength(1));
      expect(kIsDonor, isFalse);
    });

    test('pindah akun swaps the session role', () async {
      final c = controllerWith((req) => req.url.path.endsWith('/switch-role')
          ? _ok('DONATUR', roles: ['PENERIMA', 'DONATUR'], token: 'donor-token')
          : _ok('PENERIMA', roles: ['PENERIMA', 'DONATUR']));
      await c.login(email: 'rina@unand.ac.id', password: 'rahasia123');
      await c.completeLogin('PENERIMA');

      expect(await c.switchRole('DONATUR'), isTrue);
      expect(requests.last.headers['Authorization'], 'Bearer access-abc');
      expect(AppSession.instance.role, 'DONATUR');
      expect(AppSession.instance.accessToken, 'donor-token');
    });

    test('register can pick both roles, never none', () async {
      final c = controllerWith((_) => _ok('PENERIMA', roles: ['PENERIMA', 'DONATUR']));
      c.toggleRole(AccountRole.donatur);
      expect(c.rolesLabel, 'Mahasiswa & Donatur');
      c.toggleRole(AccountRole.mahasiswa);
      c.toggleRole(AccountRole.donatur); // last one stays
      expect(c.roles, {AccountRole.donatur});
      c.toggleRole(AccountRole.mahasiswa);

      await c.register(
          fullName: 'Rina Pratiwi', email: 'rina@mail.com', phone: '', password: 'rahasia123');
      expect(jsonDecode(requests.single.body)['roles'], ['PENERIMA', 'DONATUR']);
      expect(AppSession.instance.roles, ['PENERIMA', 'DONATUR']);
    });

    test('register sends the chosen role and requires 8+ char password', () async {
      final c = controllerWith((_) => _ok('DONATUR'));
      c.toggleRole(AccountRole.donatur);
      c.toggleRole(AccountRole.mahasiswa);

      expect(
          await c.register(
              fullName: 'Kantin Bu Siti', email: 'siti@mail.com', phone: '', password: 'pendek'),
          isFalse);
      expect(c.errorFor('password'), 'Minimal 8 karakter');
      expect(requests, isEmpty);

      expect(
          await c.register(
              fullName: 'Kantin Bu Siti',
              email: 'siti@mail.com',
              phone: '0812 3456 7890',
              password: 'rahasia123'),
          isTrue);
      final body = jsonDecode(requests.single.body) as Map<String, dynamic>;
      expect(requests.single.url.path, '/api/v1/auth/register');
      expect(body['roles'], ['DONATUR']);
      expect(body['phone'], '081234567890');
      expect(body['fullName'], 'Kantin Bu Siti');
    });

    test('password strength grows with length, digits and symbols', () {
      expect(AuthController.passwordStrength(''), 0);
      expect(AuthController.passwordStrength('abc'), 1);
      expect(AuthController.passwordStrength('abcdefgh'), 1);
      expect(AuthController.passwordStrength('abcdefg1'), 2);
      expect(AuthController.passwordStrength('Abcdefgh12'), 3);
    });

    test('signOut clears the token', () async {
      final c = controllerWith((_) => _ok('PENERIMA'));
      await c.login(email: 'sari@unand.ac.id', password: 'rahasia123');
      await AppSession.instance.signOut();
      expect(AppSession.instance.isSignedIn, isFalse);
      expect(ApiConfig.headers().containsKey('Authorization'), isFalse);
    });
  });

  group('Auth screens', () {
    testWidgets('login shows field errors on empty submit', (tester) async {
      final c = controllerWith((_) => _ok('PENERIMA'));
      await tester.pumpWidget(MaterialApp(home: LoginScreen(controller: c)));
      await tester.pumpAndSettle();

      expect(find.text('Masuk'), findsWidgets);
      await tester.tap(find.text('Masuk').last);
      await tester.pumpAndSettle();

      expect(find.text('Masukkan email'), findsOneWidget);
      expect(find.text('Masukkan kata sandi'), findsOneWidget);
      expect(requests, isEmpty);
    });

    testWidgets('register: role step, identity validation, then password step',
        (tester) async {
      final c = controllerWith((_) => _ok('DONATUR'));
      await tester.pumpWidget(MaterialApp(home: RegisterScreen(controller: c)));
      await tester.pumpAndSettle();

      expect(find.text('1/3'), findsOneWidget);
      // Donor only: add Donatur, remove Mahasiswa.
      await tester.tap(find.text('Donatur'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mahasiswa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      // Step 2 label follows the chosen role; empty submit stays on step 2.
      expect(find.text('2/3'), findsOneWidget);
      expect(find.text('Nama usaha atau nama kamu'), findsOneWidget);
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text('Masukkan nama usaha atau nama kamu'), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), 'Kantin Bu Siti');
      await tester.enterText(find.byType(TextField).at(1), 'Siti@Mail.com');
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(find.text('3/3'), findsOneWidget);
      expect(find.text('siti@mail.com'), findsOneWidget); // summary, lower-cased
      await tester.enterText(find.byType(TextField), 'rahasia123');
      await tester.pump();
      expect(find.text('Cukup'), findsOneWidget);
      expect(requests, isEmpty);
    });

    testWidgets('login secondary button opens register', (tester) async {
      tester.view.physicalSize = const Size(390, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buat akun baru'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);
    });
  });
}
