import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';

class StaggeredEntrance extends StatelessWidget {
  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      return child;
    }
    final delay = Duration(milliseconds: 70 * index);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.enter + delay,
      curve: Interval(
        (delay.inMilliseconds /
                (AppMotion.enter.inMilliseconds + delay.inMilliseconds))
            .clamp(0.0, 0.85),
        1,
        curve: AppMotion.curve,
      ),
      builder: (context, value, _) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: child,
          ),
        );
      },
    );
  }
}
