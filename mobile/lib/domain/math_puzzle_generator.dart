import 'dart:math';

import 'answer_options.dart';
import 'math_puzzle.dart';

enum _Op { add, subtract, multiply, divide, missingAdd }

/// Generates integer math questions. Difficulty rises with [round].
class MathPuzzleGenerator {
  MathPuzzleGenerator({Random? random}) : _random = random ?? Random();

  final Random _random;

  MathPuzzle next({required int round}) {
    final safeRound = round < 1 ? 1 : round;
    for (var attempt = 0; attempt < 80; attempt++) {
      final puzzle = _tryBuild(safeRound);
      if (puzzle != null) {
        return puzzle;
      }
    }
    throw StateError('Failed to generate a valid math puzzle');
  }

  MathPuzzle? _tryBuild(int round) {
    final op = _opsFor(round)[_random.nextInt(_opsFor(round).length)];
    final int a;
    final int b;
    final int answer;
    final String prompt;

    switch (op) {
      case _Op.add:
        a = _rand(1, _addMax(round));
        b = _rand(1, _addMax(round));
        answer = a + b;
        prompt = 'What is $a + $b?';
      case _Op.subtract:
        a = _rand(1, _addMax(round));
        b = _rand(0, a);
        answer = a - b;
        prompt = 'What is $a − $b?';
      case _Op.multiply:
        a = _rand(1, _mulMax(round));
        b = _rand(1, _mulMax(round));
        answer = a * b;
        prompt = 'What is $a × $b?';
      case _Op.divide:
        b = _rand(2, _mulMax(round));
        answer = _rand(1, _mulMax(round));
        a = b * answer;
        prompt = 'What is $a ÷ $b?';
      case _Op.missingAdd:
        a = _rand(1, _addMax(round));
        answer = _rand(0, _addMax(round));
        b = a + answer;
        prompt = 'What number belongs in: $a + ? = $b';
    }

    if (answer < 0) {
      return null;
    }

    final options = generateAnswerOptions(answer, random: _random);
    if (options.length != 4 || !options.contains(answer)) {
      return null;
    }
    final swap = round % 3 == 1;
    return MathPuzzle(
      prompt: prompt,
      answer: answer,
      options: options,
      spans: _spans(op: op, a: a, b: b, swapAB: swap),
    );
  }

  List<MathPromptSpan> _spans({
    required _Op op,
    required int a,
    required int b,
    required bool swapAB,
  }) {
    final first = swapAB ? MathSpanKind.numberB : MathSpanKind.numberA;
    final second = swapAB ? MathSpanKind.numberA : MathSpanKind.numberB;
    if (op == _Op.missingAdd) {
      return [
        const MathPromptSpan('What number belongs in: ', MathSpanKind.plain),
        MathPromptSpan('$a', first),
        const MathPromptSpan(' + ', MathSpanKind.operator),
        const MathPromptSpan('?', MathSpanKind.plain),
        const MathPromptSpan(' = ', MathSpanKind.operator),
        MathPromptSpan('$b', MathSpanKind.numberC),
      ];
    }
    final symbol = switch (op) {
      _Op.add => ' + ',
      _Op.subtract => ' − ',
      _Op.multiply => ' × ',
      _Op.divide => ' ÷ ',
      _Op.missingAdd => ' + ',
    };
    return [
      const MathPromptSpan('What is ', MathSpanKind.plain),
      MathPromptSpan('$a', first),
      MathPromptSpan(symbol, MathSpanKind.operator),
      MathPromptSpan('$b', second),
      const MathPromptSpan('?', MathSpanKind.plain),
    ];
  }

  List<_Op> _opsFor(int round) {
    if (round <= 3) {
      return const [_Op.add, _Op.subtract];
    }
    if (round <= 6) {
      return const [_Op.add, _Op.subtract, _Op.multiply];
    }
    return _Op.values;
  }

  int _addMax(int round) {
    if (round <= 3) {
      return 10;
    }
    if (round <= 6) {
      return 20;
    }
    return 50;
  }

  int _mulMax(int round) {
    if (round <= 3) {
      return 5;
    }
    if (round <= 6) {
      return 10;
    }
    return 12;
  }

  int _rand(int min, int max) {
    if (max < min) {
      return min;
    }
    return min + _random.nextInt(max - min + 1);
  }
}
