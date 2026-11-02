import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/data/fish/fish_puzzle.dart';
import 'package:puzzlerush/data/fish/rescue_puzzle_repository.dart';
import 'package:puzzlerush/domain/rescue_outcome.dart';
import 'package:puzzlerush/state/rescue_controller.dart';

class _FakeSource implements RescuePuzzleSource {
  _FakeSource(this.puzzle);

  final FishPuzzle? puzzle;

  @override
  Future<void> prefetch() async {}

  @override
  Future<FishPuzzle> takePuzzle() async {
    final value = puzzle;
    if (value == null) {
      throw Exception('unavailable');
    }
    return value;
  }
}

FishPuzzle fixturePuzzle() {
  final json =
      jsonDecode(File('test/fixtures/fish/valid_puzzle.json').readAsStringSync())
          as Map<String, dynamic>;
  return FishPuzzle(
    imageBytes: Uint8List.fromList(base64.decode(json['question'] as String)),
    fish: json['fish'] as int,
    chest: json['chest'] as int,
  );
}

void main() {
  test('loads a question without revealing the answer before submit', () async {
    final controller = RescueController(source: _FakeSource(fixturePuzzle()));
    await controller.load();
    expect(controller.status, RescueViewStatus.ready);
    expect(controller.question, isNotNull);
    expect(controller.question!.options, contains(controller.question!.answer));
    expect(controller.outcome, RescueOutcome.declined);

    controller.selectAnswer(controller.question!.answer);
    expect(controller.status, RescueViewStatus.answered);
    expect(controller.outcome, RescueOutcome.succeeded);
  });

  test('maps a missing puzzle to unavailable', () async {
    final controller = RescueController(source: _FakeSource(null));
    await controller.load();
    expect(controller.status, RescueViewStatus.unavailable);
    expect(controller.outcome, RescueOutcome.unavailable);
  });
}
