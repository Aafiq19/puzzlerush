import 'package:flutter/foundation.dart';

import '../data/fish/fish_puzzle.dart';
import '../data/fish/rescue_puzzle_repository.dart';
import '../domain/rescue_outcome.dart';
import '../domain/rescue_question.dart';
import '../domain/rescue_question_generator.dart';

enum RescueViewStatus { loading, ready, unavailable, answered }

class RescueController extends ChangeNotifier {
  RescueController({
    RescuePuzzleSource? source,
    RescueQuestionGenerator? generator,
  }) : _source = source,
       _generator = generator ?? RescueQuestionGenerator();

  final RescuePuzzleSource? _source;
  final RescueQuestionGenerator _generator;

  RescueViewStatus status = RescueViewStatus.loading;
  FishPuzzle? puzzle;
  RescueQuestion? question;
  int? selected;

  Future<void> load() async {
    final source = _source;
    if (source == null) {
      status = RescueViewStatus.unavailable;
      notifyListeners();
      return;
    }
    try {
      final fetched = await source.takePuzzle();
      puzzle = fetched;
      question = _generator.next(fetched.counts);
      status = RescueViewStatus.ready;
    } catch (_) {
      status = RescueViewStatus.unavailable;
    }
    notifyListeners();
  }

  void selectAnswer(int value) {
    if (status != RescueViewStatus.ready || question == null) {
      return;
    }
    selected = value;
    status = RescueViewStatus.answered;
    notifyListeners();
  }

  RescueOutcome get outcome {
    if (status == RescueViewStatus.unavailable) {
      return RescueOutcome.unavailable;
    }
    if (status == RescueViewStatus.answered &&
        question != null &&
        selected != null &&
        question!.isCorrect(selected!)) {
      return RescueOutcome.succeeded;
    }
    if (status == RescueViewStatus.answered) {
      return RescueOutcome.failed;
    }
    return RescueOutcome.declined;
  }
}
