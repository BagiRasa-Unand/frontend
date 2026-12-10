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

http.Response _ok(String role) => http.Response(
      jsonEncode({
        'success': true,
        'message': 'Login berhasil.',
        'data': {
          'user': {
            'id': 'user-42',
            'email': 'sari@unand.ac.id',
            'full_name': 'Sari Wulandari',
            'role': role,
          },
          'accessToken': 'access-abc',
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
      expect(await c.login(email: 'bukan-email', password: ''), isFalse);
      expect(c.errorFor('email'), 'Format email belum benar');
      expect(c.errorFor('password'), 'Masukkan kata sandi');
      expect(requests, isEmpty);
    });

    test('successful login saves the session and sends the token afterwards', () async {
      final c = controllerWith((_) => _ok('DONATUR'));
      expect(await c.login(email: ' sari@unand.ac.id ', password: 'rahasia123'), isTrue);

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
      expect(await c.login(email: 'sari@unand.ac.id', password: 'salah'), isFalse);
      expect(c.serverError, 'Email atau password tidak valid.');
      expect(AppSession.instance.isSignedIn, isFalse);
    });

    test('register sends the chosen role and requires 8+ char password', () async {
      final c = controllerWith((_) => _ok('DONATUR'));
      c.setRole(AccountRole.donatur);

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
      expect(body['role'], 'DONATUR');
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
      await tester.tap(find.text('Donatur'));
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
