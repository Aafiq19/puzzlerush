import 'dart:async';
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

class _IdleTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

FishPuzzle fixturePuzzle() {
  final json =
      jsonDecode(
            File('test/fixtures/fish/valid_puzzle.json').readAsStringSync(),
          )
          as Map<String, dynamic>;
  return FishPuzzle(
    imageBytes: Uint8List.fromList(base64.decode(json['question'] as String)),
    fish: json['fish'] as int,
    chest: json['chest'] as int,
  );
}

void main() {
  test('loads a question without revealing the answer before submit', () async {
    final controller = RescueController(
      source: _FakeSource(fixturePuzzle()),
      tickerFactory: (period, onTick) => _IdleTimer(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.status, RescueViewStatus.loading);
    expect(controller.question, isNotNull);
    expect(controller.question!.options, contains(controller.question!.answer));
    expect(controller.outcome, RescueOutcome.declined);

    controller.markImageReady();
    expect(controller.status, RescueViewStatus.ready);

    controller.selectAnswer(controller.question!.answer);
    expect(controller.status, RescueViewStatus.answered);
    expect(controller.outcome, RescueOutcome.succeeded);
    controller.selectAnswer(0);
    expect(controller.status, RescueViewStatus.answered);
    expect(controller.outcome, RescueOutcome.succeeded);
  });

  test('maps a missing puzzle to unavailable', () async {
    final controller = RescueController(source: _FakeSource(null));
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.status, RescueViewStatus.unavailable);
    expect(controller.outcome, RescueOutcome.unavailable);
  });

  test(
    'countdown starts only after the image is ready and times out once',
    () async {
      var now = DateTime.utc(2026, 1, 1, 12);
      late void Function() onTick;
      var ticksStarted = 0;
      final controller = RescueController(
        source: _FakeSource(fixturePuzzle()),
        clock: () => now,
        tickerFactory: (period, tick) {
          ticksStarted += 1;
          onTick = tick;
          return _IdleTimer();
        },
      );
      addTearDown(controller.dispose);
      await controller.load();
      expect(ticksStarted, 0);
      controller.markImageReady();
      expect(ticksStarted, 1);
      expect(controller.remainingSeconds, 6);

      now = now.add(const Duration(seconds: 6));
      onTick();
      expect(controller.status, RescueViewStatus.timedOut);
      expect(controller.outcome, RescueOutcome.failed);
      expect(controller.isSettled, isTrue);
      controller.selectAnswer(controller.question!.answer);
      expect(controller.status, RescueViewStatus.timedOut);
    },
  );

  test('backgrounding after the deadline fails the rescue', () async {
    var now = DateTime.utc(2026, 1, 1, 12);
    final controller = RescueController(
      source: _FakeSource(fixturePuzzle()),
      clock: () => now,
      tickerFactory: (period, onTick) => _IdleTimer(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    controller.markImageReady();
    now = now.add(const Duration(seconds: 7));
    controller.onAppBackgrounded();
    expect(controller.status, RescueViewStatus.timedOut);
  });
}
