import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/core/rush_audio.dart';
import 'package:puzzlerush/data/api/auth_repository.dart';
import 'package:puzzlerush/data/api/backend_api_client.dart';
import 'package:puzzlerush/data/api/token_store.dart';
import 'package:puzzlerush/state/auth_controller.dart';
import 'package:puzzlerush/ui/screens/forgot_password_screen.dart';
import 'package:puzzlerush/ui/screens/login_screen.dart';
import 'package:puzzlerush/ui/screens/profile_screen.dart';
import 'package:puzzlerush/ui/screens/register_screen.dart';
import 'package:puzzlerush/ui/screens/reset_password_screen.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';

void main() {
  testWidgets('forgot password opens from login and back returns there', (
    tester,
  ) async {
    await tester.pumpWidget(PuzzleRushApp(audio: RushAudio(_SilentAudio())));
    await _openLogin(tester);
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset your password'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(ForgotPasswordScreen),
        matching: find.byTooltip('Back'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
  });

  testWidgets('forgot password validates email and stays neutral', (
    tester,
  ) async {
    var calls = 0;
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        calls += 1;
        expect(request.url.path, '/auth/forgot-password');
        return http.Response(
          '{"message":"If an account exists for that email, a reset code has been sent."}',
          202,
        );
      }),
    );
    await tester.pumpWidget(
      PuzzleRushApp(backendClient: api, audio: RushAudio(_SilentAudio())),
    );
    await _openLogin(tester);
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(PrimaryButton, 'Send reset code'));
    await tester.pump();
    expect(find.text('Enter an email address.'), findsOneWidget);
    expect(calls, 0);

    await tester.enterText(_field(ForgotPasswordScreen), 'not-an-email');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Send reset code'));
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(calls, 0);

    await tester.enterText(_field(ForgotPasswordScreen), 'missing@example.com');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Send reset code'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(
      find.text(
        'If an account exists for that email, a reset code has been sent.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('mismatched passwords do not call the reset API', (tester) async {
    var calls = 0;
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        calls += 1;
        return http.Response('{}', 500);
      }),
    );
    await tester.pumpWidget(
      PuzzleRushApp(backendClient: api, audio: RushAudio(_SilentAudio())),
    );
    await _openReset(tester);
    await tester.enterText(_field(ResetPasswordScreen, 0), 'aafiq@example.com');
    await tester.enterText(_field(ResetPasswordScreen, 1), '123456');
    await tester.enterText(_field(ResetPasswordScreen, 2), 'newpassword1');
    await tester.enterText(_field(ResetPasswordScreen, 3), 'different1');
    await _tapLabeled(tester, 'Update password');
    await tester.pump();
    expect(find.text('Passwords must match.'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('a bad reset code shows one generic error', (tester) async {
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        return http.Response(
          '{"detail":"That reset code is invalid or has expired."}',
          400,
        );
      }),
    );
    await tester.pumpWidget(
      PuzzleRushApp(backendClient: api, audio: RushAudio(_SilentAudio())),
    );
    await _openReset(tester);
    await _fillReset(tester, confirm: 'newpassword1');
    await _tapLabeled(tester, 'Update password');
    await tester.pumpAndSettle();
    expect(
      find.text('That reset code is invalid or has expired.'),
      findsOneWidget,
    );
    expect(find.text('Traceback'), findsNothing);
    expect(find.text('Choose a new password'), findsOneWidget);
  });

  testWidgets('a successful reset returns to login and stores no JWT', (
    tester,
  ) async {
    final store = MemoryTokenStore();
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        return http.Response(
          '{"message":"Password updated. Sign in with your new password."}',
          200,
        );
      }),
    );
    final auth = AuthController(AuthRepository(api: api, store: store));
    await tester.pumpWidget(
      PuzzleRushApp(
        authController: auth,
        backendClient: api,
        audio: RushAudio(_SilentAudio()),
      ),
    );
    await _openReset(tester);
    await _fillReset(tester, confirm: 'newpassword1');
    await _tapLabeled(tester, 'Update password');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.text('Password updated. Sign in with your new password.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Welcome back,'), findsNothing);
    expect(auth.isSignedIn, isFalse);
    expect(await store.read('jwt'), isNull);
    expect(await store.read('username'), isNull);
  });

  testWidgets('profile can add and verify a recovery email', (tester) async {
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/auth/login') {
          return http.Response(
            '{"access_token":"tok","token_type":"bearer","username":"aafiq"}',
            200,
          );
        }
        if (request.url.path == '/auth/recovery-email') {
          expect(request.headers['Authorization'], 'Bearer tok');
          return http.Response(
            '{"message":"A verification code has been sent."}',
            200,
          );
        }
        if (request.url.path == '/auth/email/confirm') {
          return http.Response(
            '{"id":"11111111-1111-1111-1111-111111111111","username":"aafiq","email":"aafiq@example.com","email_verified":true}',
            200,
          );
        }
        return http.Response('{"detail":"no"}', 404);
      }),
    );
    await tester.pumpWidget(
      PuzzleRushApp(backendClient: api, audio: RushAudio(_SilentAudio())),
    );
    await _openLogin(tester);
    await tester.enterText(_field(LoginScreen, 0), 'aafiq');
    await tester.enterText(_field(LoginScreen, 1), 'secret123');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Sign in'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('No verified recovery email yet.'), findsOneWidget);
    expect(
      find.text(
        'Used only for password recovery. This is not your display name.',
      ),
      findsOneWidget,
    );
    final email = find.descendant(
      of: find.byType(ProfileScreen),
      matching: find.widgetWithText(TextField, 'Recovery email'),
    );
    await tester.ensureVisible(email);
    await tester.enterText(email, 'aafiq@example.com');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Send code'));
    await tester.pumpAndSettle();
    expect(find.text('A verification code has been sent.'), findsOneWidget);

    final code = find.descendant(
      of: find.byType(ProfileScreen),
      matching: find.widgetWithText(TextField, 'Verification code'),
    );
    await tester.ensureVisible(code);
    await tester.enterText(code, '123456');
    await tester.tap(find.text('Confirm email'));
    await tester.pumpAndSettle();
    expect(find.text('Verification code confirmed.'), findsOneWidget);
    expect(find.text('Email verified'), findsOneWidget);
    expect(find.text('aafiq@example.com'), findsWidgets);
    expect(find.widgetWithText(PrimaryButton, 'Send code'), findsNothing);
    expect(find.text('Confirm email'), findsNothing);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

    await tester.tap(find.text('Use a different email'));
    await tester.pumpAndSettle();
    expect(find.text('Email verified'), findsOneWidget);
    expect(find.text('aafiq@example.com'), findsWidgets);
    expect(find.widgetWithText(PrimaryButton, 'Send code'), findsOneWidget);
    expect(find.text('Confirm email'), findsOneWidget);
  });

  testWidgets('profile shows a send failure when the mailer is unavailable', (
    tester,
  ) async {
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/auth/login') {
          return http.Response(
            '{"access_token":"tok","token_type":"bearer","username":"aafiq"}',
            200,
          );
        }
        if (request.url.path == '/auth/recovery-email') {
          return http.Response(
            '{"detail":"We could not send the verification email. Try again in a moment."}',
            503,
          );
        }
        return http.Response('{"detail":"no"}', 404);
      }),
    );
    await tester.pumpWidget(
      PuzzleRushApp(backendClient: api, audio: RushAudio(_SilentAudio())),
    );
    await _openLogin(tester);
    await tester.enterText(_field(LoginScreen, 0), 'aafiq');
    await tester.enterText(_field(LoginScreen, 1), 'secret123');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Sign in'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    final email = find.descendant(
      of: find.byType(ProfileScreen),
      matching: find.widgetWithText(TextField, 'Recovery email'),
    );
    await tester.ensureVisible(email);
    await tester.enterText(email, 'aafiq@example.com');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Send code'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not send the verification email. Try again.'),
      findsOneWidget,
    );
    expect(find.text('A verification code has been sent.'), findsNothing);
    expect(find.text('No verified recovery email yet.'), findsOneWidget);
  });

  testWidgets('registration sends an optional email and still signs in', (
    tester,
  ) async {
    String? postedEmail;
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        postedEmail = body['email'] as String?;
        return http.Response(
          '{"access_token":"tok","token_type":"bearer","username":"aafiq","email":"aafiq@example.com","email_verified":false}',
          201,
        );
      }),
    );
    await tester.pumpWidget(
      PuzzleRushApp(backendClient: api, audio: RushAudio(_SilentAudio())),
    );
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in / Register'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Need an account? Register'));
    await tester.pumpAndSettle();
    await tester.enterText(_field(RegisterScreen, 0), 'Aafiq');
    await tester.enterText(_field(RegisterScreen, 1), 'aafiq');
    await tester.enterText(_field(RegisterScreen, 2), 'secret123');
    await tester.enterText(_field(RegisterScreen, 3), 'secret123');
    await tester.enterText(_field(RegisterScreen, 4), 'aafiq@example.com');
    await tester.ensureVisible(
      find.widgetWithText(PrimaryButton, 'Create account'),
    );
    await tester.tap(find.widgetWithText(PrimaryButton, 'Create account'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(postedEmail, 'aafiq@example.com');
    expect(find.text('Welcome back,'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Recovery email pending verification.'), findsOneWidget);
    expect(find.text('Signed in as aafiq'), findsOneWidget);
  });
}

Future<void> _openLogin(WidgetTester tester) async {
  await tester.tap(find.text('Profile'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sign in / Register'));
  await tester.pumpAndSettle();
}

Future<void> _openReset(WidgetTester tester) async {
  await _openLogin(tester);
  await tester.tap(find.text('Forgot password?'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('I have a reset code'));
  await tester.pumpAndSettle();
}

Future<void> _fillReset(WidgetTester tester, {required String confirm}) async {
  await tester.enterText(_field(ResetPasswordScreen, 0), 'aafiq@example.com');
  await tester.enterText(_field(ResetPasswordScreen, 1), '123456');
  await tester.enterText(_field(ResetPasswordScreen, 2), 'newpassword1');
  await tester.enterText(_field(ResetPasswordScreen, 3), confirm);
}

Future<void> _tapLabeled(WidgetTester tester, String label) async {
  final button = find.widgetWithText(PrimaryButton, label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
}

Finder _field(Type screen, [int index = 0]) {
  return find
      .descendant(of: find.byType(screen), matching: find.byType(TextField))
      .at(index);
}

class _SilentAudio implements RushAudioBackend {
  @override
  Future<void> pauseMusic() async {}

  @override
  Future<void> playEffect(String asset) async {}

  @override
  Future<void> playMusic(String asset, {required double volume}) async {}

  @override
  Future<void> resumeMusic() async {}

  @override
  Future<void> stopMusic() async {}
}
