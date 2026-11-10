import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/core/rush_audio.dart';
import 'package:puzzlerush/data/backend/backend_api_client.dart';
import 'package:puzzlerush/state/profile_controller.dart';
import 'package:puzzlerush/ui/widgets/auth_form_shake.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';
import 'package:puzzlerush/ui/widgets/rush_mascot.dart';

void main() {
  testWidgets('mascot entrance finishes and pumpAndSettle returns', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: RushMascot())),
    );
    await tester.pumpAndSettle();
    expect(find.byType(RushMascot), findsOneWidget);
  });

  testWidgets('reduced motion and disableAnimations skip mascot motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(body: RushMascotHero()),
        ),
      ),
    );
    expect(find.byType(Hero), findsNothing);
    expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('a new auth error shakes the form once', (tester) async {
    Future<void> pumpShake(String? error, int signal, {bool reduce = false}) {
      return tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduce),
            child: Scaffold(
              body: AuthFormShake(
                error: error,
                signal: signal,
                child: const Text('form'),
              ),
            ),
          ),
        ),
      );
    }

    await pumpShake(null, 0);
    await pumpShake('Invalid username or password.', 1);
    await tester.pump(const Duration(milliseconds: 40));
    final moving = tester.widget<Transform>(
      find.ancestor(of: find.text('form'), matching: find.byType(Transform)),
    );
    expect(moving.transform.getTranslation().x.abs(), greaterThan(0));
    await tester.pumpAndSettle();

    await pumpShake('Invalid username or password.', 2, reduce: true);
    await tester.pump(const Duration(milliseconds: 40));
    final still = tester.widget<Transform>(find.byType(Transform).last);
    expect(still.transform.getTranslation().x, 0);
  });

  testWidgets('login and register share one mascot hero tag', (tester) async {
    await tester.pumpWidget(PuzzleRushApp(audio: RushAudio(_SilentAudio())));
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in / Register'));
    await tester.pumpAndSettle();

    expect(tester.widget<Hero>(find.byType(Hero)).tag, rushMascotHeroTag);

    await tester.tap(find.text('Need an account? Register'));
    await tester.pumpAndSettle();
    expect(find.byType(Hero), findsOneWidget);
    expect(tester.widget<Hero>(find.byType(Hero)).tag, rushMascotHeroTag);
  });

  testWidgets('login shows a check before the existing home navigation', (
    tester,
  ) async {
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        return http.Response(
          '{"access_token":"tok","token_type":"bearer","username":"aafiq"}',
          200,
        );
      }),
    );
    await tester.pumpWidget(
      PuzzleRushApp(backendClient: api, audio: RushAudio(_SilentAudio())),
    );
    await _openLogin(tester);
    await _fillLogin(tester);
    await tester.tap(find.widgetWithText(PrimaryButton, 'Sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back,'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
  });

  testWidgets('a busy login button ignores a second tap', (tester) async {
    final gate = Completer<http.Response>();
    var calls = 0;
    final api = BackendApiClient(
      httpClient: MockClient((request) {
        calls += 1;
        return gate.future;
      }),
    );
    await tester.pumpWidget(
      PuzzleRushApp(backendClient: api, audio: RushAudio(_SilentAudio())),
    );
    await _openLogin(tester);
    await _fillLogin(tester);
    final button = find.widgetWithText(PrimaryButton, 'Sign in');
    await tester.tap(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
    expect(calls, 1);

    gate.complete(
      http.Response(
        '{"access_token":"tok","token_type":"bearer","username":"aafiq"}',
        200,
      ),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('login keeps the existing invalid-password copy', (tester) async {
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        return http.Response('{"detail":"nope"}', 401);
      }),
    );
    await tester.pumpWidget(
      PuzzleRushApp(backendClient: api, audio: RushAudio(_SilentAudio())),
    );
    await _openLogin(tester);
    await _fillLogin(tester);
    await tester.tap(find.widgetWithText(PrimaryButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Invalid username or password.'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('register still creates a session after the check', (
    tester,
  ) async {
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        return http.Response(
          '{"access_token":"tok","token_type":"bearer","username":"aafiq"}',
          201,
        );
      }),
    );
    await tester.pumpWidget(
      PuzzleRushApp(backendClient: api, audio: RushAudio(_SilentAudio())),
    );
    await _openLogin(tester);
    await tester.tap(find.text('Need an account? Register'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Aafiq');
    await tester.enterText(find.byType(TextField).at(1), 'aafiq');
    await tester.enterText(find.byType(TextField).at(2), 'secret123');
    await tester.enterText(find.byType(TextField).at(3), 'secret123');
    final create = find.widgetWithText(PrimaryButton, 'Create account');
    await tester.ensureVisible(create);
    await tester.pump();
    await tester.tap(create);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Signed in as aafiq'), findsOneWidget);
  });

  testWidgets('reduced motion skips the success wait', (tester) async {
    final profile = ProfileController.memory();
    await profile.load();
    await profile.setReduceMotion(true);
    addTearDown(profile.dispose);
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        return http.Response(
          '{"access_token":"tok","token_type":"bearer","username":"aafiq"}',
          200,
        );
      }),
    );
    await tester.pumpWidget(
      PuzzleRushApp(
        profileController: profile,
        backendClient: api,
        audio: RushAudio(_SilentAudio()),
      ),
    );
    await _openLogin(tester);
    expect(find.byType(Hero), findsNothing);
    await _fillLogin(tester);
    await tester.tap(find.widgetWithText(PrimaryButton, 'Sign in'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Welcome back,'), findsOneWidget);
  });
}

Future<void> _openLogin(WidgetTester tester) async {
  await tester.tap(find.text('Profile'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sign in / Register'));
  await tester.pumpAndSettle();
}

Future<void> _fillLogin(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).at(0), 'aafiq');
  await tester.enterText(find.byType(TextField).at(1), 'secret123');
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
