import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/data/api/auth_repository.dart';
import 'package:puzzlerush/data/api/backend_api_client.dart';
import 'package:puzzlerush/data/api/token_store.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_result.dart';
import 'package:puzzlerush/domain/owner_keys.dart';
import 'package:puzzlerush/state/auth_controller.dart';
import 'package:puzzlerush/state/profile_controller.dart';
import 'package:puzzlerush/ui/widgets/player_avatar.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';

AuthController _auth(MemoryTokenStore store) {
  final api = BackendApiClient(
    httpClient: MockClient((request) async {
      if (request.url.path == '/auth/login') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final username = body['username'] as String;
        return http.Response(
          '{"access_token":"$username-token","token_type":"bearer","username":"$username"}',
          200,
        );
      }
      if (request.url.path == '/me') {
        final token = request.headers['Authorization']!.split(' ').last;
        final username = token.replaceAll('-token', '');
        return http.Response(
          '{"id":"11111111-1111-1111-1111-111111111111","username":"$username"}',
          200,
        );
      }
      return http.Response('{"detail":"unexpected"}', 500);
    }),
  );
  return AuthController(AuthRepository(api: api, store: store));
}

Future<void> _signIn(WidgetTester tester, String username) async {
  await tester.tap(find.text('Profile'));
  await tester.pumpAndSettle();
  final signIn = find.text('Sign in / Register');
  if (signIn.evaluate().isNotEmpty) {
    await tester.tap(signIn);
    await tester.pumpAndSettle();
  }
  await tester.enterText(find.byType(TextField).at(0), username);
  await tester.enterText(find.byType(TextField).at(1), 'secret123');
  final signInButton = find.widgetWithText(PrimaryButton, 'Sign in');
  await tester.ensureVisible(signInButton);
  await tester.tap(signInButton);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('switching accounts replaces the visible username everywhere', (
    tester,
  ) async {
    final store = MemoryTokenStore();
    final profile = ProfileController.memory(displayName: 'Nickname');
    await profile.load();
    addTearDown(profile.dispose);
    final auth = _auth(store);

    await tester.pumpWidget(
      PuzzleRushApp(authController: auth, profileController: profile),
    );

    await _signIn(tester, 'alice');
    expect(auth.username, 'alice');
    expect(find.text('alice'), findsWidgets);
    expect(find.text('Nickname'), findsNothing);
    expect(find.text('Signed in as alice'), findsWidgets);
    expect(find.text('bob'), findsNothing);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(auth.isSignedIn, isFalse);
    expect(find.text('Playing as a guest'), findsWidgets);
    expect(find.text('Nickname'), findsWidgets);
    expect(find.text('Signed in as alice'), findsNothing);

    await _signIn(tester, 'bob');
    expect(auth.username, 'bob');
    expect(find.text('Nickname'), findsNothing);
    expect(find.text('Signed in as bob'), findsWidgets);
    expect(find.text('Signed in as alice'), findsNothing);
    expect(profile.stats.displayName, 'bob');
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('bob'), findsWidgets);
    expect(find.text('alice'), findsNothing);
    expect(await store.read('username'), 'bob');
  });

  testWidgets('restored session shows the stored username', (tester) async {
    final store = MemoryTokenStore();
    await store.write('jwt', 'carol-token');
    await store.write('username', 'carol');
    final auth = _auth(store);
    await auth.load();
    await auth.verifyRestoredSession();

    await tester.pumpWidget(PuzzleRushApp(authController: auth));
    await tester.pumpAndSettle();

    expect(find.text('Signed in as carol'), findsWidgets);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('carol'), findsWidgets);
    expect(find.text('Best score'), findsOneWidget);
  });

  testWidgets('long usernames wrap on profile without overflow', (
    tester,
  ) async {
    final store = MemoryTokenStore();
    final auth = _auth(store);
    await tester.pumpWidget(
      PuzzleRushApp(
        authController: auth,
        profileController: ProfileController.memory(
          displayName: 'Very Long Local Nickname For PuzzleRush',
        ),
      ),
    );
    await _signIn(tester, 'super_long_username_value');
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('super_long_username_value'), findsWidgets);
    expect(find.byType(PlayerAvatar), findsWidgets);
  });

  testWidgets('authenticated home shows this-device stats', (tester) async {
    final store = MemoryTokenStore();
    final profile = ProfileController.memory(
      displayName: 'Guest',
      results: [
        GameResult(
          id: 'guest-run',
          mode: GameModeId.survival,
          score: 400,
          correct: 3,
          attempted: 3,
          bestCombo: 3,
          endedAt: DateTime.utc(2026, 1, 1),
        ),
        GameResult(
          id: 'dana-run',
          mode: GameModeId.survival,
          score: 275,
          correct: 2,
          attempted: 2,
          bestCombo: 2,
          endedAt: DateTime.utc(2026, 1, 2),
          ownerKey: OwnerKeys.account('dana'),
        ),
      ],
    );
    await profile.load();
    addTearDown(profile.dispose);
    final auth = _auth(store);
    await tester.pumpWidget(
      PuzzleRushApp(authController: auth, profileController: profile),
    );
    expect(find.text('Best score'), findsNothing);

    await _signIn(tester, 'dana');
    expect(find.text('Best score'), findsOneWidget);
    expect(find.text('275'), findsWidgets);
    expect(find.text('400'), findsNothing);
    expect(
      find.text('Personal stats from games on this device.'),
      findsOneWidget,
    );
  });

  testWidgets('Home, Profile, and Progress follow the active owner', (
    tester,
  ) async {
    final store = MemoryTokenStore();
    final profile = ProfileController.memory(
      results: [
        GameResult(
          id: 'guest',
          mode: GameModeId.survival,
          score: 50,
          correct: 1,
          attempted: 1,
          bestCombo: 1,
          endedAt: DateTime.utc(2026, 1, 1),
        ),
        GameResult(
          id: 'alice',
          mode: GameModeId.survival,
          score: 400,
          correct: 3,
          attempted: 3,
          bestCombo: 3,
          endedAt: DateTime.utc(2026, 1, 2),
          ownerKey: OwnerKeys.account('alice'),
        ),
        GameResult(
          id: 'bob',
          mode: GameModeId.survival,
          score: 900,
          correct: 5,
          attempted: 5,
          bestCombo: 5,
          endedAt: DateTime.utc(2026, 1, 3),
          ownerKey: OwnerKeys.account('bob'),
        ),
      ],
    );
    await profile.load();
    addTearDown(profile.dispose);
    final auth = _auth(store);

    await tester.pumpWidget(
      PuzzleRushApp(authController: auth, profileController: profile),
    );
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('50'), findsWidgets);
    expect(find.text('400'), findsNothing);
    expect(find.text('900'), findsNothing);

    await _signIn(tester, 'alice');
    expect(find.text('Best score'), findsOneWidget);
    expect(find.text('400'), findsWidgets);
    expect(find.text('900'), findsNothing);
    expect(find.text('50'), findsNothing);

    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('400'), findsWidgets);
    expect(find.text('900'), findsNothing);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('400'), findsWidgets);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('50'), findsWidgets);
    expect(find.text('400'), findsNothing);

    await _signIn(tester, 'bob');
    expect(find.text('900'), findsWidgets);
    expect(find.text('400'), findsNothing);
    expect(find.text('50'), findsNothing);
  });
}
