import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/data/fish/fish_api_client.dart';
import 'package:puzzlerush/data/fish/fish_api_error.dart';

import 'fish_api_parser_test.dart';

void main() {
  test('fetchPuzzle parses a 200 JSON body', () async {
    final body = fixture('valid_puzzle.json');
    final client = FishApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/rescue/puzzle');
        expect(request.url.host, isNot('marcconrad.com'));
        return http.Response(body, 200, headers: {'content-type': 'text/html'});
      }),
    );
    final puzzle = await client.fetchPuzzle();
    expect(puzzle.fish, 6);
    expect(puzzle.chest, 3);
  });

  test('maps HTTP errors, timeouts, and network failures', () async {
    final statusClient = FishApiClient(
      httpClient: MockClient((_) async => http.Response('nope', 500)),
    );
    await expectLater(
      statusClient.fetchPuzzle(),
      throwsA(
        isA<FishApiError>().having(
          (e) => e.code,
          'code',
          FishApiErrorCode.httpStatus,
        ),
      ),
    );

    final timeoutClient = FishApiClient(
      timeout: const Duration(milliseconds: 20),
      httpClient: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response('{}', 200);
      }),
    );
    await expectLater(
      timeoutClient.fetchPuzzle(),
      throwsA(
        isA<FishApiError>().having(
          (e) => e.code,
          'code',
          FishApiErrorCode.timeout,
        ),
      ),
    );

    final networkClient = FishApiClient(
      httpClient: MockClient((_) async {
        throw http.ClientException('offline');
      }),
    );
    await expectLater(
      networkClient.fetchPuzzle(),
      throwsA(
        isA<FishApiError>().having(
          (e) => e.code,
          'code',
          FishApiErrorCode.network,
        ),
      ),
    );
  });
}
