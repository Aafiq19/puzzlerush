import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/game_state.dart';
import 'secondary_button.dart';

bool shouldCelebrateVictory(GameState state) {
  return state.gameOverReason == GameOverReason.roundsCompleted;
}

Future<void> showVictoryCelebration(BuildContext context) {
  if (MediaQuery.disableAnimationsOf(context)) {
    return Future.value();
  }
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Skip celebration',
    barrierColor: AppColors.ink.withValues(alpha: 0.45),
    transitionDuration: AppMotion.of(context, AppMotion.enter),
    pageBuilder: (dialogContext, animation, secondary) {
      return const VictoryCelebration();
    },
  );
}

class VictoryCelebration extends StatefulWidget {
  const VictoryCelebration({super.key});

  @override
  State<VictoryCelebration> createState() => _VictoryCelebrationState();
}

class _VictoryCelebrationState extends State<VictoryCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  var _closed = false;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(vsync: this, duration: AppMotion.celebrate)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _dismiss();
        }
      })
      ..forward();
  }

  void _dismiss() {
    if (_closed || !mounted) {
      return;
    }
    _closed = true;
    Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: _dismiss,
                child: AnimatedBuilder(
                  animation: _motion,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _ConfettiPainter(progress: _motion.value),
                    );
                  },
                ),
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: AnimatedBuilder(
                  animation: _motion,
                  builder: (context, child) {
                    final t = Curves.easeOutBack.transform(
                      _motion.value.clamp(0, 1),
                    );
                    return Transform.scale(
                      scale: 0.86 + (0.14 * t),
                      child: child,
                    );
                  },
                  child: Semantics(
                    liveRegion: true,
                    label: 'Victory. You did it. All 10 missions completed.',
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxWidth: 360),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusLg,
                        ),
                        border: Border.all(color: AppColors.gold),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.emoji_events_rounded,
                            size: 72,
                            color: AppColors.gold,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          const Text(
                            'YOU DID IT!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          const Text(
                            'All 10 missions completed!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SecondaryButton(
                            label: 'Continue',
                            compact: true,
                            onPressed: _dismiss,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress});

  final double progress;

  static final _pieces = List<_Piece>.generate(28, (index) {
    final random = Random(index * 17 + 3);
    return _Piece(
      x: random.nextDouble(),
      drift: (random.nextDouble() - 0.5) * 0.35,
      size: 6 + random.nextDouble() * 8,
      color: const [
        AppColors.gold,
        AppColors.primary,
        AppColors.reward,
        AppColors.success,
        AppColors.info,
      ][index % 5],
      rotation: random.nextDouble() * pi,
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final piece in _pieces) {
      final y = -20 + (size.height + 40) * progress;
      final x = piece.x * size.width + piece.drift * size.width * progress;
      paint.color = piece.color.withValues(alpha: 1 - (progress * 0.25));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(piece.rotation + progress * pi);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: piece.size,
            height: piece.size * 0.45,
          ),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _Piece {
  const _Piece({
    required this.x,
    required this.drift,
    required this.size,
    required this.color,
    required this.rotation,
  });

  final double x;
  final double drift;
  final double size;
  final Color color;
  final double rotation;
}
