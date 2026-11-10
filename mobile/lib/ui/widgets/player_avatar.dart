import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';

/// Deterministic illustrated avatar. Not a user-uploaded photo.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.seed,
    this.size = 88,
    this.idle = true,
  });

  final String seed;
  final double size;
  final bool idle;

  @override
  Widget build(BuildContext context) {
    final style = AvatarStyle.fromSeed(seed);
    final face = _AvatarFace(style: style, size: size);
    final reduce = MediaQuery.disableAnimationsOf(context) || !idle;
    if (reduce) {
      return face;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.92, end: 1),
      duration: AppMotion.of(context, AppMotion.enter),
      curve: AppMotion.curve,
      builder: (context, value, child) {
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.scale(scale: value, child: child),
        );
      },
      child: face,
    );
  }
}

class AvatarStyle {
  const AvatarStyle({
    required this.background,
    required this.accent,
    required this.icon,
  });

  final Color background;
  final Color accent;
  final IconData icon;

  static const _palettes = [
    (AppColors.primarySoft, AppColors.primary),
    (AppColors.successSoft, AppColors.success),
    (AppColors.warningSoft, AppColors.warning),
    (AppColors.errorSoft, AppColors.error),
    (AppColors.infoSoft, AppColors.info),
    (AppColors.secondarySoft, AppColors.secondary),
  ];

  static const _icons = [
    Icons.extension_rounded,
    Icons.sports_esports_rounded,
    Icons.auto_awesome_rounded,
    Icons.psychology_alt_rounded,
    Icons.bolt_rounded,
    Icons.favorite_rounded,
  ];

  factory AvatarStyle.fromSeed(String seed) {
    final hash = seed.hashCode.abs();
    final palette = _palettes[hash % _palettes.length];
    return AvatarStyle(
      background: palette.$1,
      accent: palette.$2,
      icon: _icons[(hash ~/ 7) % _icons.length],
    );
  }
}

class _AvatarFace extends StatelessWidget {
  const _AvatarFace({required this.style, required this.size});

  final AvatarStyle style;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Player avatar',
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: style.background,
            border: Border.all(
              color: style.accent.withValues(alpha: 0.28),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: style.accent.withValues(alpha: 0.16),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: size * 0.12,
                right: size * 0.14,
                child: Container(
                  width: size * 0.18,
                  height: size * 0.18,
                  decoration: BoxDecoration(
                    color: style.accent.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Icon(style.icon, size: size * 0.46, color: style.accent),
            ],
          ),
        ),
      ),
    );
  }
}

abstract final class Initials {
  static String of(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) {
      return 'G';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }
}
