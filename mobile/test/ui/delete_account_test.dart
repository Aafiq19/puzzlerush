import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/core/rush_audio.dart';
import 'package:puzzlerush/data/api/auth_repository.dart';
import 'package:puzzlerush/data/api/backend_api_client.dart';
import 'package:puzzlerush/data/api/token_store.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_result.dart';
import 'package:puzzlerush/domain/owner_keys.dart';
import 'package:puzzlerush/state/auth_controller.dart';
import 'package:puzzlerush/state/profile_controller.dart';
import 'package:puzzlerush/ui/screens/login_screen.dart';
import 'package:puzzlerush/ui/screens/settings_screen.dart';
import 'package:puzzlerush/ui/widgets/danger_button.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';

void main() {
  testWidgets('guest settings hide delete account', (tester) async {
    await tester.pumpWidget(PuzzleRushApp(audio: RushAudio(_SilentAudio())));
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Delete account'), findsNothing);
    expect(find.text('Guest — scores stay on this device'), findsOneWidget);
  });

  testWidgets('cancel leaves the account signed in', (tester) async {
    var deletes = 0;
    final harness = await _signedIn(tester, onDelete: () => deletes += 1);
    await _openDeleteDialog(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(harness.auth.isSignedIn, isTrue);
    expect(deletes, 0);
    expect(harness.profile.stats.bestScore, 40);
  });

  testWidgets('delete account removes only that owner and signs out', (
    tester,
  ) async {
    final harness = await _signedIn(tester);
    await _openDeleteDialog(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'Current password'),
      'secret123',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(DangerButton, 'Delete account'),
      ),
    );
    await tester.pumpAndSettle();
    expect(harness.auth.isSignedIn, isFalse);
    expect(find.byType(SettingsScreen), findsNothing);
    expect(harness.profile.stats.bestScore, 10);
    expect(harness.profile.stats.hapticsEnabled, isTrue);
    expect(harness.profile.stats.displayName, 'Player');
  });
}

class _Harness {
  _Harness(this.auth, this.profile);

  final AuthController auth;
  final ProfileController profile;
}

Future<_Harness> _signedIn(
  WidgetTester tester, {
  void Function()? onDelete,
}) async {
  final api = BackendApiClient(
    httpClient: MockClient((request) async {
      if (request.url.path == '/auth/login') {
        return http.Response(
          '{"access_token":"tok","token_type":"bearer","username":"aafiq"}',
          200,
        );
      }
      if (request.method == 'DELETE' && request.url.path == '/auth/account') {
        onDelete?.call();
        return http.Response('', 204);
      }
      return http.Response('{"detail":"no"}', 404);
    }),
  );
  final auth = AuthController(
    AuthRepository(api: api, store: MemoryTokenStore()),
  );
  final profile = ProfileController.memory(
    displayName: 'Player',
    results: [
      GameResult(
        id: 'guest-run',
        mode: GameModeId.survival,
        score: 10,
        correct: 1,
        attempted: 1,
        bestCombo: 1,
        endedAt: DateTime.utc(2026),
        ownerKey: OwnerKeys.guest,
      ),
      GameResult(
        id: 'account-run',
        mode: GameModeId.survival,
        score: 40,
        correct: 1,
        attempted: 1,
        bestCombo: 1,
        endedAt: DateTime.utc(2026, 1, 2),
        ownerKey: OwnerKeys.account('aafiq'),
      ),
    ],
  );
  await profile.load();
  await tester.pumpWidget(
    PuzzleRushApp(
      authController: auth,
      profileController: profile,
      backendClient: api,
      audio: RushAudio(_SilentAudio()),
    ),
  );
  await tester.tap(find.text('Profile'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sign in / Register'));
  await tester.pumpAndSettle();
  await tester.enterText(_field(LoginScreen, 0), 'aafiq');
  await tester.enterText(_field(LoginScreen, 1), 'secret123');
  await tester.tap(find.widgetWithText(PrimaryButton, 'Sign in'));
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Profile'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Settings'));
  await tester.pumpAndSettle();
  expect(find.text('Delete account'), findsOneWidget);
  return _Harness(auth, profile);
}

Future<void> _openDeleteDialog(WidgetTester tester) async {
  final button = find.widgetWithText(DangerButton, 'Delete account');
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
  expect(
    find.textContaining('permanently deletes the account'),
    findsOneWidget,
  );
}

Finder _field(Type screen, int index) {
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
