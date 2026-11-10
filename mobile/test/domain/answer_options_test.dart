import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/domain/answer_options.dart';

void main() {
  test(
    'includes the correct answer among four distinct non-negative options',
    () {
      final random = Random(1);
      for (final answer in [0, 1, 7, 12, 50]) {
        final options = generateAnswerOptions(answer, random: random);
        expect(options, hasLength(4));
        expect(options.toSet(), hasLength(4));
        expect(options, contains(answer));
        expect(options.every((n) => n >= 0), isTrue);
      }
    },
  );

  test('same seed produces the same shuffle', () {
    final a = generateAnswerOptions(8, random: Random(42));
    final b = generateAnswerOptions(8, random: Random(42));
    expect(a, b);
  });
}
