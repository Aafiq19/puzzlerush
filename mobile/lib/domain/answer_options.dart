import 'dart:math';

/// Four distinct non-negative options including [correct], shuffled.
List<int> generateAnswerOptions(
  int correct, {
  required Random random,
  int count = 4,
}) {
  if (correct < 0) {
    throw ArgumentError.value(correct, 'correct', 'must be >= 0');
  }
  if (count < 2) {
    throw ArgumentError.value(count, 'count', 'must be >= 2');
  }

  final options = <int>{correct};
  var offset = 1;
  while (options.length < count) {
    final plus = correct + offset;
    final minus = correct - offset;
    if (minus >= 0) {
      options.add(minus);
    }
    options.add(plus);
    if (options.length < count) {
      options.add(correct + offset + 3);
    }
    offset++;
    if (offset > 200) {
      break;
    }
  }

  final list = options.take(count).toList()..shuffle(random);
  if (!list.contains(correct)) {
    list[0] = correct;
    list.shuffle(random);
  }
  return List<int>.unmodifiable(list);
}
