import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';

const rushMascotHeroTag = 'rush-mascot';

class RushMascotHero extends StatelessWidget {
  const RushMascotHero({super.key, this.size = 148});

  final double size;

  @override
  Widget build(BuildContext context) {
    final mascot = RushMascot(size: size);
    if (MediaQuery.disableAnimationsOf(context)) {
      return mascot;
    }
    return Hero(
      tag: rushMascotHeroTag,
      flightShuttleBuilder: (context, animation, direction, from, to) {
        final hero = to.widget as Hero;
        return hero.child;
      },
      child: mascot,
    );
  }
}

class RushMascot extends StatelessWidget {
  const RushMascot({super.key, this.size = 148});

  final double size;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final child = CustomPaint(
      size: Size.square(size),
      painter: const _MascotPainter(),
    );
    if (reduce) {
      return child;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.of(context, const Duration(milliseconds: 900)),
      curve: AppMotion.curve,
      builder: (context, bob, painted) {
        final dy = -6 * sin(bob * pi);
        return Transform.translate(offset: Offset(0, dy), child: painted);
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.86, end: 1),
        duration: AppMotion.of(context, AppMotion.enter),
        curve: AppMotion.curve,
        builder: (context, value, painted) {
          return Opacity(
            opacity: value.clamp(0, 1),
            child: Transform.scale(scale: value, child: painted),
          );
        },
        child: child,
      ),
    );
  }
}

class AuthDecorations extends StatelessWidget {
  const AuthDecorations({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -40,
            right: -30,
            child: _blob(160, AppColors.primarySoft),
          ),
          Positioned(
            top: 120,
            left: -50,
            child: _blob(120, AppColors.success.withValues(alpha: 0.12)),
          ),
          Positioned(
            bottom: 80,
            right: -40,
            child: _blob(140, AppColors.reward.withValues(alpha: 0.16)),
          ),
        ],
      ),
    );
  }

  Widget _blob(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _MascotPainter extends CustomPainter {
  const _MascotPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final body = Paint()..color = AppColors.primary;
    final belly = Paint()..color = AppColors.surface;
    final ink = Paint()..color = AppColors.ink;
    final gold = Paint()..color = AppColors.reward;

    final cx = size.width / 2;
    final cy = size.height / 2;
    canvas.drawCircle(Offset(cx, cy + 8), size.width * 0.36, body);
    canvas.drawCircle(Offset(cx, cy + 16), size.width * 0.22, belly);
    canvas.drawCircle(Offset(cx - 22, cy - 28), 16, body);
    canvas.drawCircle(Offset(cx + 22, cy - 28), 16, body);
    canvas.drawCircle(Offset(cx - 22, cy - 28), 6, gold);
    canvas.drawCircle(Offset(cx + 22, cy - 28), 6, gold);
    canvas.drawCircle(Offset(cx - 10, cy - 2), 5, ink);
    canvas.drawCircle(Offset(cx + 10, cy - 2), 5, ink);
    canvas.drawCircle(Offset(cx - 8, cy - 4), 1.6, belly);
    canvas.drawCircle(Offset(cx + 12, cy - 4), 1.6, belly);
    final smile = Path()
      ..moveTo(cx - 10, cy + 10)
      ..quadraticBezierTo(cx, cy + 18, cx + 10, cy + 10);
    canvas.drawPath(
      smile,
      Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
