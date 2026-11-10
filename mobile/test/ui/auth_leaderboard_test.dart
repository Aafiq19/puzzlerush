import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/data/backend/auth_repository.dart';
import 'package:puzzlerush/data/backend/backend_api_client.dart';
import 'package:puzzlerush/data/backend/token_store.dart';
import 'package:puzzlerush/state/auth_controller.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';

void main() {
  testWidgets('profile offers sign-in for guests and shows signed-in status', (
    tester,
  ) async {
    await tester.pumpWidget(const PuzzleRushApp());
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in / Register'), findsOneWidget);
    expect(find.text('Guest'), findsWidgets);
  });

  testWidgets('leaderboard lists public ranks without signing in', (
    tester,
  ) async {
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        expect(request.url.path, '/leaderboard');
        return http.Response(
          '{"mode":"survival","entries":[{"rank":1,"username":"alpha","score":225,"correct":2,"rescue_used":false}]}',
          200,
        );
      }),
    );
    await tester.pumpWidget(PuzzleRushApp(backendClient: api));
    await tester.tap(find.text('Leaderboard'));
    await tester.pumpAndSettle();
    expect(find.text('Ranks'), findsOneWidget);
    expect(find.text('alpha'), findsOneWidget);
    expect(find.text('225'), findsOneWidget);
  });

  testWidgets('register form stores a session', (tester) async {
    final store = MemoryTokenStore();
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        expect(request.url.path, '/auth/register');
        return http.Response(
          '{"access_token":"tok","token_type":"bearer","username":"aafiq"}',
          201,
        );
      }),
    );
    final auth = AuthController(AuthRepository(api: api, store: store));
    await tester.pumpWidget(
      PuzzleRushApp(authController: auth, backendClient: api),
    );
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in / Register'));
    await tester.pumpAndSettle();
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
    await tester.pumpAndSettle();
    expect(auth.isSignedIn, isTrue);
    expect(find.text('Signed in as aafiq'), findsOneWidget);
  });

  testWidgets('register form validates a short password', (tester) async {
    await tester.pumpWidget(const PuzzleRushApp());
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in / Register'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Need an account? Register'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Aafiq');
    await tester.enterText(find.byType(TextField).at(1), 'aafiq');
    await tester.enterText(find.byType(TextField).at(2), 'short');
    await tester.enterText(find.byType(TextField).at(3), 'short');
    final create = find.widgetWithText(PrimaryButton, 'Create account');
    await tester.ensureVisible(create);
    await tester.pump();
    await tester.tap(create);
    await tester.pump();
    expect(find.text('Password must be at least 8 characters.'), findsWidgets);
  });
}
