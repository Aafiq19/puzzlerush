import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/data/fish/fish_api_error.dart';
import 'package:puzzlerush/data/fish/fish_api_parser.dart';

String fixture(String name) {
  return File('test/fixtures/fish/$name').readAsStringSync();
}

void main() {
  test('parses a valid JSON fixture', () {
    final puzzle = parseFishApiBody(fixture('valid_puzzle.json'));
    expect(puzzle.fish, 6);
    expect(puzzle.chest, 3);
    expect(puzzle.imageBytes.take(4), [0x89, 0x50, 0x4E, 0x47]);
    expect(puzzle.counts.equalShareValid, isTrue);
  });

  test('rejects malformed bodies', () {
    expect(
      () => parseFishApiBody(''),
      throwsA(
        isA<FishApiError>().having(
          (e) => e.code,
          'code',
          FishApiErrorCode.invalidJson,
        ),
      ),
    );
    expect(
      () => parseFishApiBody('not-json'),
      throwsA(
        isA<FishApiError>().having(
          (e) => e.code,
          'code',
          FishApiErrorCode.invalidJson,
        ),
      ),
    );
    expect(
      () => parseFishApiBody('[]'),
      throwsA(
        isA<FishApiError>().having(
          (e) => e.code,
          'code',
          FishApiErrorCode.invalidJson,
        ),
      ),
    );
    expect(
      () => parseFishApiBody('{"fish":1,"chest":2}'),
      throwsA(
        isA<FishApiError>().having(
          (e) => e.code,
          'code',
          FishApiErrorCode.missingFields,
        ),
      ),
    );
    expect(
      () =>
          parseFishApiBody('{"question":"${_png()}","fish":"nope","chest":1}'),
      throwsA(
        isA<FishApiError>().having(
          (e) => e.code,
          'code',
          FishApiErrorCode.invalidCounts,
        ),
      ),
    );
    expect(
      () => parseFishApiBody('{"question":"${_png()}","fish":21,"chest":1}'),
      throwsA(
        isA<FishApiError>().having(
          (e) => e.code,
          'code',
          FishApiErrorCode.invalidCounts,
        ),
      ),
    );
    expect(
      () => parseFishApiBody('{"question":"${_png()}","fish":-1,"chest":1}'),
      throwsA(
        isA<FishApiError>().having(
          (e) => e.code,
          'code',
          FishApiErrorCode.invalidCounts,
        ),
      ),
    );
    expect(
      () => parseFishApiBody('{"question":"@@@","fish":1,"chest":1}'),
      throwsA(
        isA<FishApiError>().having(
          (e) => e.code,
          'code',
          FishApiErrorCode.invalidImage,
        ),
      ),
    );
    expect(
      () => parseFishApiBody(
        '{"question":"${base64.encode([1, 2, 3, 4])}","fish":1,"chest":1}',
      ),
      throwsA(
        isA<FishApiError>().having(
          (e) => e.code,
          'code',
          FishApiErrorCode.invalidImage,
        ),
      ),
    );
  });
}

String _png() {
  return jsonDecode(fixture('valid_puzzle.json'))['question'] as String;
}
