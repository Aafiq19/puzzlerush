import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/data/fish/fish_api_client.dart';
import 'package:puzzlerush/domain/rescue_question_generator.dart';

/// Opt-in check against a running PuzzleRush API, which fetches the university puzzle.
///
/// Run:
/// `FISH_API_SMOKE=1 flutter test test/data/fish/fish_api_smoke_test.dart`
void main() {
  final enabled = Platform.environment['FISH_API_SMOKE'] == '1';

  test(
    'running API returns PNG bytes and integer counts',
    () async {
      final puzzle = await FishApiClient().fetchPuzzle();
      expect(puzzle.imageBytes.take(4), [0x89, 0x50, 0x4E, 0x47]);
      expect(puzzle.fish, inInclusiveRange(0, 20));
      expect(puzzle.chest, inInclusiveRange(0, 20));
      final question = RescueQuestionGenerator().next(puzzle.counts);
      expect(question.options, contains(question.answer));
      // Printed for the Step 6 manual review of generated copy.
      // ignore: avoid_print
      print(
        'fish=${puzzle.fish} chest=${puzzle.chest} '
        'template=${question.template} answer=${question.answer}\n'
        '${question.text}',
      );
    },
    skip: enabled
        ? false
        : 'Set FISH_API_SMOKE=1 to hit a running PuzzleRush API',
  );
}
