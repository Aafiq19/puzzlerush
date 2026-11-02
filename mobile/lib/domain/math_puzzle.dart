class MathPuzzle {
  const MathPuzzle({
    required this.prompt,
    required this.answer,
    required this.options,
  });

  final String prompt;
  final int answer;
  final List<int> options;

  bool isCorrect(int selected) => selected == answer;
}
