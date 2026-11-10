import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/domain/fish_counts.dart';
import 'package:puzzlerush/domain/rescue_question.dart';
import 'package:puzzlerush/domain/rescue_question_generator.dart';

void main() {
  test(
    'equal-share is used only when fish divide exactly by at least two chests',
    () {
      final generator = RescueQuestionGenerator(random: Random(1));
      final question = generator.next(const FishCounts(fish: 6, chest: 3));
      expect(question.template, RescueTemplate.equalShare);
      expect(question.answer, 2);
      expect(question.options, contains(2));
      expect(question.options, hasLength(4));
      expect(question.text, contains('shared equally'));
      expect(question.isCorrect(2), isTrue);
      expect(question.isCorrect(6), isFalse);
    },
  );

  test('zero counts still produce a valid total question', () {
    final generator = RescueQuestionGenerator(random: Random(1));
    final question = generator.next(const FishCounts(fish: 0, chest: 0));
    expect(question.template, RescueTemplate.total);
    expect(question.answer, 0);
    expect(question.options.every((n) => n >= 0), isTrue);
  });

  test(
    'every fish/chest pair in the observed range yields a valid question',
    () {
      final generator = RescueQuestionGenerator(random: Random(4));
      for (var fish = 0; fish <= 9; fish++) {
        for (var chest = 0; chest <= 11; chest++) {
          final counts = FishCounts(fish: fish, chest: chest);
          final question = generator.next(counts);
          expect(question.answer, greaterThanOrEqualTo(0));
          expect(question.options, contains(question.answer));
          expect(question.options.toSet(), hasLength(4));
          if (question.template == RescueTemplate.equalShare) {
            expect(counts.equalShareValid, isTrue);
            expect(question.answer, fish ~/ chest);
          }
          if (question.template == RescueTemplate.total) {
            expect(question.answer, fish + chest);
          }
          if (question.template == RescueTemplate.difference) {
            expect(counts.differenceValid, isTrue);
            expect(question.answer, (fish - chest).abs());
          }
        }
      }
    },
  );

  test('equal-share is preferred over other templates when it is valid', () {
    for (final seed in [1, 2, 3, 8, 15]) {
      final question = RescueQuestionGenerator(
        random: Random(seed),
      ).next(const FishCounts(fish: 8, chest: 4));
      expect(question.template, RescueTemplate.equalShare);
      expect(question.answer, 2);
    }
  });
}
