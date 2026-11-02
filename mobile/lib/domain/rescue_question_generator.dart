import 'dart:math';

import 'answer_options.dart';
import 'fish_counts.dart';
import 'rescue_question.dart';

/// Builds a rescue math question from API [FishCounts]. Never uses OCR.
class RescueQuestionGenerator {
  RescueQuestionGenerator({Random? random}) : _random = random ?? Random();

  final Random _random;

  RescueQuestion next(FishCounts counts) {
    final template = _chooseTemplate(counts);
    final int answer;
    final String text;
    switch (template) {
      case RescueTemplate.equalShare:
        answer = counts.fish ~/ counts.chest;
        text =
            'There are ${counts.fish} fish and ${counts.chest} treasure chests. '
            'If the fish are shared equally between the chests, how many fish '
            'go in each chest?';
      case RescueTemplate.total:
        answer = counts.fish + counts.chest;
        text =
            'There are ${counts.fish} fish and ${counts.chest} treasure chests. '
            'How many fish and chests are there altogether?';
      case RescueTemplate.difference:
        final moreFish = counts.fish > counts.chest;
        final larger = moreFish ? 'fish' : 'chests';
        final smaller = moreFish ? 'chests' : 'fish';
        answer = (counts.fish - counts.chest).abs();
        text =
            'There are ${counts.fish} fish and ${counts.chest} treasure chests. '
            'How many more $larger than $smaller are there?';
    }
    return RescueQuestion(
      text: text,
      answer: answer,
      options: generateAnswerOptions(answer, random: _random),
      template: template,
    );
  }

  RescueTemplate _chooseTemplate(FishCounts counts) {
    if (counts.equalShareValid) {
      return RescueTemplate.equalShare;
    }
    if (counts.differenceValid && _random.nextBool()) {
      return RescueTemplate.difference;
    }
    return RescueTemplate.total;
  }
}
