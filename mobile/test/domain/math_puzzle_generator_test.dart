import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/domain/math_puzzle_generator.dart';

void main() {
  test(
    'generated puzzles always have a non-negative answer and four options',
    () {
      final generator = MathPuzzleGenerator(random: Random(7));
      for (var round = 1; round <= 12; round++) {
        for (var i = 0; i < 20; i++) {
          final puzzle = generator.next(round: round);
          expect(puzzle.answer, greaterThanOrEqualTo(0));
          expect(puzzle.options, hasLength(4));
          expect(puzzle.options.toSet(), hasLength(4));
          expect(puzzle.options, contains(puzzle.answer));
          expect(puzzle.options.every((n) => n >= 0), isTrue);
          expect(puzzle.prompt, isNotEmpty);
          expect(puzzle.spans, isNotEmpty);
          expect(puzzle.spans.map((span) => span.text).join(), puzzle.prompt);
        }
      }
    },
  );

  test('division questions are exact', () {
    final generator = MathPuzzleGenerator(random: Random(9));
    var seenDivide = 0;
    for (var i = 0; i < 200; i++) {
      final puzzle = generator.next(round: 10);
      final match = RegExp(
        r'What is (\d+) ÷ (\d+)\?',
      ).firstMatch(puzzle.prompt);
      if (match == null) {
        continue;
      }
      seenDivide++;
      final dividend = int.parse(match.group(1)!);
      final divisor = int.parse(match.group(2)!);
      expect(dividend % divisor, 0);
      expect(puzzle.answer, dividend ~/ divisor);
    }
    expect(seenDivide, greaterThan(0));
  });

  test('early rounds only use addition and subtraction', () {
    final generator = MathPuzzleGenerator(random: Random(3));
    for (var i = 0; i < 40; i++) {
      final prompt = generator.next(round: 1).prompt;
      expect(prompt.contains('×'), isFalse);
      expect(prompt.contains('÷'), isFalse);
    }
  });

  test('the same seed repeats the first puzzle', () {
    final a = MathPuzzleGenerator(random: Random(11)).next(round: 1);
    final b = MathPuzzleGenerator(random: Random(11)).next(round: 1);
    expect(a.prompt, b.prompt);
    expect(a.answer, b.answer);
    expect(a.options, b.options);
  });
}
