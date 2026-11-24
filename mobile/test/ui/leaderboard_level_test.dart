import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/data/api/backend_api_client.dart';

void main() {
  testWidgets('leaderboard requests the selected level', (tester) async {
    final levels = <String>[];
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        expect(request.url.path, '/leaderboard');
        final level = request.url.queryParameters['level'];
        levels.add(level ?? '');
        final name = level == '2' ? 'bravo' : 'alpha';
        return http.Response(
          '{"mode":"survival","level":$level,"entries":['
          '{"rank":1,"username":"$name","score":225,"correct":2,"rescue_used":false}'
          ']}',
          200,
        );
      }),
    );
    await tester.pumpWidget(PuzzleRushApp(backendClient: api));
    await tester.tap(find.text('Leaderboard'));
    await tester.pumpAndSettle();

    expect(levels, ['1']);
    expect(find.text('alpha'), findsOneWidget);
    expect(find.text('bravo'), findsNothing);

    await tester.tap(find.text('Level 2'));
    await tester.pumpAndSettle();

    expect(levels, ['1', '2']);
    expect(find.text('bravo'), findsOneWidget);
    expect(find.text('alpha'), findsNothing);
  });
}
