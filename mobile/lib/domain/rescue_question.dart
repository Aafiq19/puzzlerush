enum RescueTemplate { equalShare, total, difference }

class RescueQuestion {
  const RescueQuestion({
    required this.text,
    required this.answer,
    required this.options,
    required this.template,
  });

  final String text;
  final int answer;
  final List<int> options;
  final RescueTemplate template;

  bool isCorrect(int selected) => selected == answer;
}
