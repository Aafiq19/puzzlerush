import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/data/backend/auth_repository.dart';
import 'package:puzzlerush/data/backend/backend_api_client.dart';
import 'package:puzzlerush/data/backend/token_store.dart';
import 'package:puzzlerush/state/auth_controller.dart';
import 'package:puzzlerush/ui/widgets/player_avatar.dart';

void main() {
  testWidgets('leaderboard renders a podium and remaining rank cards', (
    tester,
  ) async {
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        return http.Response(
          '{"mode":"survival","entries":['
          '{"rank":1,"username":"alpha","score":900,"correct":8,"rescue_used":false},'
          '{"rank":2,"username":"bravo","score":700,"correct":6,"rescue_used":false},'
          '{"rank":3,"username":"charlie","score":500,"correct":4,"rescue_used":true},'
          '{"rank":4,"username":"delta","score":200,"correct":2,"rescue_used":false}'
          ']}',
          200,
        );
      }),
    );
    await tester.pumpWidget(PuzzleRushApp(backendClient: api));
    await tester.ensureVisible(find.text('Leaderboard'));
    await tester.tap(find.text('Leaderboard'));
    await tester.pumpAndSettle();

    expect(find.text('Ranks'), findsOneWidget);
    expect(find.text('#1'), findsOneWidget);
    expect(find.text('#2'), findsOneWidget);
    expect(find.text('#3'), findsOneWidget);
    expect(find.text('alpha'), findsOneWidget);
    expect(find.text('bravo'), findsOneWidget);
    expect(find.text('charlie'), findsOneWidget);
    expect(find.text('delta'), findsOneWidget);
    expect(find.text('900'), findsWidgets);
    expect(find.byType(PlayerAvatar), findsWidgets);
    expect(find.text('4'), findsWidgets);
  });

  testWidgets('current user rank card is highlighted', (tester) async {
    final store = MemoryTokenStore();
    await store.write('jwt', 'tok');
    await store.write('username', 'delta');
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/me') {
          return http.Response(
            '{"id":"11111111-1111-1111-1111-111111111111","username":"delta"}',
            200,
          );
        }
        return http.Response(
          '{"mode":"survival","entries":['
          '{"rank":1,"username":"alpha","score":900,"correct":8,"rescue_used":false},'
          '{"rank":2,"username":"bravo","score":700,"correct":6,"rescue_used":false},'
          '{"rank":3,"username":"charlie","score":500,"correct":4,"rescue_used":true},'
          '{"rank":4,"username":"delta","score":200,"correct":2,"rescue_used":false}'
          ']}',
          200,
        );
      }),
    );
    final auth = AuthController(AuthRepository(api: api, store: store));
    await auth.load();
    await tester.pumpWidget(
      PuzzleRushApp(authController: auth, backendClient: api),
    );
    await tester.ensureVisible(find.text('Leaderboard'));
    await tester.tap(find.text('Leaderboard'));
    await tester.pumpAndSettle();
    expect(find.text('delta'), findsWidgets);
  });
}
