enum MathSpanKind { plain, numberA, numberB, numberC, operator }

class MathPromptSpan {
  const MathPromptSpan(this.text, this.kind);

  final String text;
  final MathSpanKind kind;
}

class MathPuzzle {
  const MathPuzzle({
    required this.prompt,
    required this.answer,
    required this.options,
    this.spans = const [],
  });

  final String prompt;
  final int answer;
  final List<int> options;
  final List<MathPromptSpan> spans;

  bool isCorrect(int selected) => selected == answer;
}
