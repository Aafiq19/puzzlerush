import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/data/api/auth_repository.dart';
import 'package:puzzlerush/data/api/backend_api_client.dart';
import 'package:puzzlerush/data/api/token_store.dart';
import 'package:puzzlerush/domain/owner_keys.dart';
import 'package:puzzlerush/state/auth_controller.dart';
import 'package:puzzlerush/state/profile_controller.dart';
import 'package:puzzlerush/ui/widgets/danger_button.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';
import 'package:puzzlerush/ui/widgets/rush_card.dart';
import 'package:puzzlerush/ui/widgets/rush_nav_card.dart';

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
        return http.Response(
          '{"id":"11111111-1111-1111-1111-111111111111","username":"alice"}',
          200,
        );
      }
      if (request.url.path == '/leaderboard') {
        return http.Response('{"mode":"survival","entries":[]}', 200);
      }
      return http.Response('{"detail":"unexpected"}', 500);
    }),
  );
  return AuthController(AuthRepository(api: api, store: store));
}

Future<void> _signIn(WidgetTester tester) async {
  await tester.tap(find.text('Profile'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sign in / Register'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).at(0), 'alice');
  await tester.enterText(find.byType(TextField).at(1), 'secret123');
  await tester.ensureVisible(find.widgetWithText(PrimaryButton, 'Sign in'));
  await tester.tap(find.widgetWithText(PrimaryButton, 'Sign in'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Quick Look cards show titles, subtitles, and tones', (
    tester,
  ) async {
    await tester.pumpWidget(const PuzzleRushApp());
    expect(find.widgetWithText(PrimaryButton, 'Play'), findsOneWidget);
    final cards = tester
        .widgetList<RushNavCard>(find.byType(RushNavCard))
        .toList();
    expect(cards, hasLength(2));
    expect(cards[0].title, 'Leaderboard');
    expect(cards[0].subtitle, 'See global ranks');
    expect(cards[0].tone, RushCardTone.reward);
    expect(cards[1].title, 'My Progress');
    expect(cards[1].subtitle, 'Your scores on this device');
    expect(cards[1].tone, RushCardTone.info);
    expect(find.text('See global ranks'), findsOneWidget);
    expect(find.text('Your scores on this device'), findsOneWidget);
  });

  testWidgets('Leaderboard Quick Look opens the leaderboard', (tester) async {
    await tester.pumpWidget(
      PuzzleRushApp(
        backendClient: BackendApiClient(
          httpClient: MockClient(
            (_) async => http.Response('{"mode":"survival","entries":[]}', 200),
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.text('Leaderboard'));
    await tester.tap(find.text('Leaderboard'));
    await tester.pumpAndSettle();
    expect(find.text('Ranks'), findsOneWidget);
  });

  testWidgets('My Progress Quick Look opens the Progress tab', (tester) async {
    await tester.pumpWidget(const PuzzleRushApp());
    await tester.ensureVisible(find.text('My Progress'));
    await tester.tap(find.text('My Progress'));
    await tester.pumpAndSettle();
    expect(find.text('My Progress'), findsWidgets);
    expect(find.text('No games yet'), findsOneWidget);
  });

  testWidgets('profile sign-out uses DangerButton and returns to guest', (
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
    await _signIn(tester);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.byType(DangerButton), findsOneWidget);
    expect(find.widgetWithText(DangerButton, 'Sign out'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(auth.isSignedIn, isFalse);
    expect(find.text('Playing as a guest'), findsWidgets);
  });

  testWidgets('authenticated profile shows display name and username', (
    tester,
  ) async {
    final store = MemoryTokenStore();
    final profile = ProfileController.memory(displayName: 'Nickname');
    await profile.load();
    await profile.setDisplayName('Nova', ownerKey: OwnerKeys.account('alice'));
    addTearDown(profile.dispose);
    await tester.pumpWidget(
      PuzzleRushApp(authController: _auth(store), profileController: profile),
    );
    await _signIn(tester);
    expect(find.text('Nova'), findsWidgets);
    expect(find.text('Nickname'), findsNothing);
    expect(find.text('Signed in as alice'), findsWidgets);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Nova'), findsWidgets);
    expect(find.text('Nickname'), findsNothing);
    expect(find.text('Signed in as alice'), findsOneWidget);
    expect(find.widgetWithText(DangerButton, 'Sign out'), findsOneWidget);
  });

  testWidgets('guest profile still uses the local display name', (
    tester,
  ) async {
    final profile = ProfileController.memory(displayName: 'Aafiq');
    await profile.load();
    addTearDown(profile.dispose);
    await tester.pumpWidget(PuzzleRushApp(profileController: profile));
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Aafiq'), findsWidgets);
    expect(find.text('Playing as a guest'), findsOneWidget);
    expect(find.byType(DangerButton), findsNothing);
  });

  testWidgets('long display names do not overflow at 320px', (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final profile = ProfileController.memory(
      displayName: 'Very Long Local Nickname For PuzzleRush Players',
    );
    await profile.load();
    addTearDown(profile.dispose);
    await tester.pumpWidget(PuzzleRushApp(profileController: profile));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Very Long Local Nickname'), findsWidgets);
  });
}
