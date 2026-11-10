import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

class ScoreHud extends StatelessWidget {
  const ScoreHud({super.key, required this.score, this.delta});

  final int score;
  final int? delta;

  @override
  Widget build(BuildContext context) {
    return _HudBlock(
      label: 'Score',
      value: '$score',
      footnote: delta == null ? null : '${delta! > 0 ? '+' : ''}$delta points',
    );
  }
}

class TimerHud extends StatelessWidget {
  const TimerHud({super.key, required this.label});

  /// Preformatted remaining time, for example `01:30` or `--:--`.
  final String label;

  @override
  Widget build(BuildContext context) {
    return _HudBlock(label: 'Time left', value: label);
  }
}

class LivesHud extends StatelessWidget {
  const LivesHud({super.key, required this.current, required this.max});

  final int current;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Lives $current of $max',
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (var i = 0; i < max; i++)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: AnimatedScale(
                  scale: i < current ? 1 : 0.85,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  child: AnimatedOpacity(
                    opacity: i < current ? 1 : 0.35,
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    child: Icon(
                      Icons.favorite,
                      size: 18,
                      color: i < current
                          ? AppColors.lifeLost
                          : AppColors.border,
                    ),
                  ),
                ),
              ),
            Text(
              'Lives $current / $max',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class ComboHud extends StatelessWidget {
  const ComboHud({super.key, required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final text = streak <= 0 ? 'No combo' : '×$streak combo';
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      child: Text(
        text,
        key: ValueKey(text),
        style: TextStyle(
          color: streak > 0 ? AppColors.rush : AppColors.muted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _HudBlock extends StatelessWidget {
  const _HudBlock({required this.label, required this.value, this.footnote});

  final String label;
  final String value;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: footnote == null ? '$label $value' : '$label $value, $footnote',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              child: Text(
                value,
                key: ValueKey(value),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (footnote != null)
              Text(footnote!, style: const TextStyle(color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}
