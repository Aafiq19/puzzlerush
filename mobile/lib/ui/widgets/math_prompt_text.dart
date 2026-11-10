import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/rush_tokens.dart';
import '../../domain/math_puzzle.dart';

class MathPromptText extends StatelessWidget {
  const MathPromptText({super.key, required this.puzzle});

  final MathPuzzle puzzle;

  @override
  Widget build(BuildContext context) {
    final tokens = RushTokens.of(context);
    final child = puzzle.spans.isEmpty
        ? Text(
            puzzle.prompt,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          )
        : Text.rich(
            TextSpan(
              children: [
                for (final span in puzzle.spans)
                  TextSpan(
                    text: span.text,
                    style: TextStyle(
                      color: _color(span.kind, tokens),
                      fontWeight: span.kind == MathSpanKind.plain
                          ? FontWeight.w700
                          : FontWeight.w800,
                    ),
                  ),
              ],
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, height: 1.3),
          );
    return Semantics(
      label: puzzle.prompt,
      child: ExcludeSemantics(child: child),
    );
  }

  Color _color(MathSpanKind kind, RushTokens tokens) {
    return switch (kind) {
      MathSpanKind.plain => AppColors.ink,
      MathSpanKind.numberA => tokens.numberA,
      MathSpanKind.numberB => tokens.numberB,
      MathSpanKind.numberC => tokens.numberC,
      MathSpanKind.operator => tokens.operator,
    };
  }
}
