import 'dart:math';

import 'answer_options.dart';
import 'math_puzzle.dart';

enum _Op { add, subtract, multiply, divide, missingAdd }

/// Generates integer math questions. Difficulty rises with [round].
class MathPuzzleGenerator {
  MathPuzzleGenerator({Random? random}) : _random = random ?? Random();

  final Random _random;

  MathPuzzle next({required int round, int level = 1}) {
    final safeRound = round < 1 ? 1 : round;
    final safeLevel = level < 1 ? 1 : (level > 5 ? 5 : level);
    for (var attempt = 0; attempt < 80; attempt++) {
      final puzzle = _tryBuild(safeRound, safeLevel);
      if (puzzle != null) {
        return puzzle;
      }
    }
    throw StateError('Failed to generate a valid math puzzle');
  }

  MathPuzzle? _tryBuild(int round, int level) {
    final ops = _opsFor(round, level);
    final op = ops[_random.nextInt(ops.length)];
    final int a;
    final int b;
    final int answer;
    final String prompt;

    switch (op) {
      case _Op.add:
        a = _rand(1, _addMax(round, level));
        b = _rand(1, _addMax(round, level));
        answer = a + b;
        prompt = 'What is $a + $b?';
      case _Op.subtract:
        a = _rand(1, _addMax(round, level));
        b = _rand(0, a);
        answer = a - b;
        prompt = 'What is $a − $b?';
      case _Op.multiply:
        a = _rand(1, _mulMax(round, level));
        b = _rand(1, _mulMax(round, level));
        answer = a * b;
        prompt = 'What is $a × $b?';
      case _Op.divide:
        b = _rand(2, _mulMax(round, level));
        answer = _rand(1, _mulMax(round, level));
        a = b * answer;
        prompt = 'What is $a ÷ $b?';
      case _Op.missingAdd:
        a = _rand(1, _addMax(round, level));
        answer = _rand(0, _addMax(round, level));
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

  /// Level 1 uses the original round bands. Levels 2 and 3 shift into those
  /// bands earlier. Levels 4 and 5 raise the caps above the original hard band.
  List<_Op> _opsFor(int round, int level) {
    if (level <= 1) {
      return _opsForRound(round);
    }
    if (level == 2) {
      return _opsForRound(round + 3);
    }
    if (level == 3) {
      return _opsForRound(round + 6);
    }
    return _Op.values;
  }

  List<_Op> _opsForRound(int round) {
    if (round <= 3) {
      return const [_Op.add, _Op.subtract];
    }
    if (round <= 6) {
      return const [_Op.add, _Op.subtract, _Op.multiply];
    }
    return _Op.values;
  }

  int _addMax(int round, int level) {
    if (level <= 1) {
      return _addMaxRound(round);
    }
    if (level == 2) {
      return _addMaxRound(round + 3);
    }
    if (level == 3) {
      return _addMaxRound(round + 6);
    }
    if (level == 4) {
      return 80;
    }
    return 120;
  }

  int _addMaxRound(int round) {
    if (round <= 3) {
      return 10;
    }
    if (round <= 6) {
      return 20;
    }
    return 50;
  }

  int _mulMax(int round, int level) {
    if (level <= 1) {
      return _mulMaxRound(round);
    }
    if (level == 2) {
      return _mulMaxRound(round + 3);
    }
    if (level == 3) {
      return _mulMaxRound(round + 6);
    }
    if (level == 4) {
      return 15;
    }
    return 20;
  }

  int _mulMaxRound(int round) {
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
