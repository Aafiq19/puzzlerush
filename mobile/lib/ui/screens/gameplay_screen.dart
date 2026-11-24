import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_routes.dart';
import '../../core/rush_audio.dart';
import '../../core/rush_haptics.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/game_state.dart';
import '../../domain/rescue_outcome.dart';
import '../../state/game_controller.dart';
import '../../state/profile_controller.dart';
import '../../state/run_completion.dart';
import '../widgets/answer_card.dart';
import '../widgets/rush_backdrop.dart';
import '../widgets/app_header.dart';
import '../widgets/primary_button.dart';
import '../widgets/question_card.dart';
import '../widgets/secondary_button.dart';
import '../widgets/status_chips.dart';
import '../widgets/victory_celebration.dart';

class GameplayScreen extends StatefulWidget {
  const GameplayScreen({super.key});

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen> {
  AppLifecycleListener? _lifecycle;
  late final GameController _controller;
  var _openedGameOver = false;
  var _pauseDialogOpen = false;
  var _rescueOfferOpen = false;
  var _soundedAttempt = 0;
  late final RushAudio _audio;

  @override
  void initState() {
    super.initState();
    _controller = context.read<GameController>();
    _audio = context.read<RushAudio>();
    _controller.addListener(_onController);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _audio.beginRun();
      }
    });
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused) {
          _controller.pauseFromLifecycle();
          _audio.pauseForBackground();
        } else if (state == AppLifecycleState.resumed) {
          _audio.resumeFromForeground();
        }
      },
    );
  }

  void _onController() {
    if (!mounted) {
      return;
    }
    final controller = context.read<GameController>();
    final phase = controller.state.phase;
    if (phase == GamePhase.showingFeedback &&
        controller.state.attemptedCount != _soundedAttempt) {
      _soundedAttempt = controller.state.attemptedCount;
      if (controller.state.lastAnswerCorrect == true) {
        _audio.playCorrect();
      } else if (controller.state.lastAnswerCorrect == false) {
        _audio.playIncorrect();
      }
    }
    if (phase == GamePhase.gameOver && !_openedGameOver) {
      _openedGameOver = true;
      final snapshot = controller.state;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) {
          return;
        }
        await context.read<RunCompletionHandler>()(
          snapshot,
          ownerKey: controller.ownerKey,
        );
        if (!mounted) {
          return;
        }
        _audio.endRun();
        if (shouldCelebrateVictory(snapshot)) {
          _audio.playVictory();
          await showVictoryCelebration(context);
          if (!mounted) {
            return;
          }
        }
        Navigator.pushReplacementNamed(
          context,
          AppRoutes.gameOver,
          arguments: snapshot,
        );
      });
      return;
    }
    if (phase == GamePhase.offeringRescue && !_rescueOfferOpen) {
      _rescueOfferOpen = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) {
          return;
        }
        final takeRescue = await showRescueOfferDialog(context);
        if (!mounted) {
          _controller.resolveRescue(RescueOutcome.declined);
          return;
        }
        if (takeRescue == true) {
          final outcome = await Navigator.pushNamed<RescueOutcome>(
            context,
            AppRoutes.rescue,
          );
          _controller.resolveRescue(outcome ?? RescueOutcome.declined);
        } else {
          _controller.resolveRescue(RescueOutcome.declined);
        }
        _rescueOfferOpen = false;
      });
      return;
    }
    if (phase == GamePhase.paused && !_pauseDialogOpen) {
      _pauseDialogOpen = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) {
          return;
        }
        await showPauseDialog(context, controller);
        _pauseDialogOpen = false;
      });
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onController);
    _lifecycle?.dispose();
    _audio.endRun();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<GameController>();
    final state = controller.state;
    final puzzle = state.puzzle;
    final awaiting = state.phase == GamePhase.awaitingAnswer;
    final feedback = state.phase == GamePhase.showingFeedback;
    final offeringRescue = state.phase == GamePhase.offeringRescue;

    return RushScaffold(
      style: RushBackdropStyle.play,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: state.mode.name,
                onBack: () => exitToHome(context),
                trailing: IconButton(
                  tooltip: 'Pause',
                  onPressed: state.phase == GamePhase.paused || offeringRescue
                      ? null
                      : controller.pause,
                  icon: const Icon(Icons.pause_rounded),
                  color: AppColors.ink,
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ScoreHud(
                      score: state.score,
                      delta: feedback && (state.lastPointsAwarded ?? 0) > 0
                          ? state.lastPointsAwarded
                          : null,
                    ),
                  ),
                  Expanded(
                    child: TimerHud(label: formatClock(state.remainingSeconds)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  if (state.lives != null && state.mode.startingLives != null)
                    LivesHud(
                      current: state.lives!,
                      max: state.mode.startingLives!,
                    )
                  else
                    const Text(
                      'Practice',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  const Spacer(),
                  ComboHud(streak: state.comboStreak),
                ],
              ),
              if (state.mode.roundLimit != null) ...[
                const SizedBox(height: AppSpacing.xs),
                LinearProgressIndicator(
                  value: (state.round / state.mode.roundLimit!).clamp(0, 1),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(99),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: AnimatedSwitcher(
                  duration: AppMotion.of(context, AppMotion.question),
                  child: QuestionCard(
                    key: ValueKey(state.round),
                    puzzle: puzzle,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (feedback || offeringRescue) ...[
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  child: _FeedbackPanel(
                    key: ValueKey(state.lastSelected),
                    state: state,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (feedback)
                  PrimaryButton(
                    label: 'Continue',
                    onPressed: controller.continueAfterFeedback,
                  ),
              ] else ...[
                const Text(
                  'Choose the correct answer',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.xs),
                _AnswerGrid(
                  options: puzzle?.options ?? const [],
                  gameState: state,
                  enabled: awaiting,
                  onSelect: (value) {
                    RushHaptics.light(context.read<ProfileController>());
                    context.read<RushAudio>().playTap();
                    controller.selectAnswer(value);
                  },
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Text(
                roundLabel(state),
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnswerGrid extends StatelessWidget {
  const _AnswerGrid({
    required this.options,
    required this.gameState,
    required this.enabled,
    required this.onSelect,
  });

  final List<int> options;
  final GameState gameState;
  final bool enabled;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    if (options.length < 4) {
      return const SizedBox.shrink();
    }
    Widget card(int value) {
      return Expanded(
        child: AnswerCard(
          label: '$value',
          state: _cardState(value),
          onPressed: enabled ? () => onSelect(value) : null,
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            card(options[0]),
            const SizedBox(width: AppSpacing.xs),
            card(options[1]),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            card(options[2]),
            const SizedBox(width: AppSpacing.xs),
            card(options[3]),
          ],
        ),
      ],
    );
  }

  AnswerCardState _cardState(int value) {
    if (gameState.phase != GamePhase.showingFeedback) {
      return AnswerCardState.idle;
    }
    if (value == gameState.puzzle?.answer) {
      return AnswerCardState.correct;
    }
    if (value == gameState.lastSelected &&
        gameState.lastAnswerCorrect == false) {
      return AnswerCardState.incorrect;
    }
    return AnswerCardState.idle;
  }
}

class _FeedbackPanel extends StatefulWidget {
  const _FeedbackPanel({super.key, required this.state});

  final GameState state;

  @override
  State<_FeedbackPanel> createState() => _FeedbackPanelState();
}

class _FeedbackPanelState extends State<_FeedbackPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake;
  var _startedShake = false;

  bool get _correct => widget.state.lastAnswerCorrect == true;

  @override
  void initState() {
    super.initState();
    _shake = AnimationController(vsync: this, duration: AppMotion.shake);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_startedShake || _correct) {
      return;
    }
    _startedShake = true;
    if (!MediaQuery.disableAnimationsOf(context)) {
      _shake.forward();
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final points = state.lastPointsAwarded ?? 0;
    final accent = _correct ? AppColors.success : AppColors.error;
    final title = _correct ? 'Correct answer!' : 'Not quite!';
    final detail = _correct
        ? '+$points points'
        : 'Give it another try next time!';
    final semantic = [
      title,
      if (state.lastSelected != null) 'You chose ${state.lastSelected}.',
      if (!_correct && state.puzzle != null)
        'Correct answer ${state.puzzle!.answer}.',
      detail,
    ].join(' ');

    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) {
        final offset = _correct
            ? 0.0
            : (sin(_shake.value * pi * 4) * (1 - _shake.value) * 8);
        return Transform.translate(offset: Offset(offset, 0), child: child);
      },
      child: Semantics(
        liveRegion: true,
        label: semantic,
        child: ExcludeSemantics(
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.press),
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppSpacing.radius),
              border: Border.all(color: accent, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _correct
                          ? Icons.check_circle_rounded
                          : Icons.cancel_rounded,
                      color: accent,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                if (state.lastSelected != null)
                  Text('You chose ${state.lastSelected}.'),
                if (!_correct && state.puzzle != null)
                  Text('Correct answer ${state.puzzle!.answer}.'),
                const SizedBox(height: AppSpacing.xxs),
                Text(detail, style: const TextStyle(color: AppColors.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool?> showRescueOfferDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Rescue challenge'),
        content: const Text(
          'You lost your last life. Solve one Fish puzzle to continue with 1 life, or end the run.',
        ),
        actions: [
          PrimaryButton(
            label: 'Take rescue',
            compact: true,
            onPressed: () => Navigator.pop(dialogContext, true),
          ),
          const SizedBox(height: AppSpacing.xs),
          SecondaryButton(
            label: 'End run',
            compact: true,
            onPressed: () => Navigator.pop(dialogContext, false),
          ),
        ],
      );
    },
  );
}

Future<void> showPauseDialog(BuildContext context, GameController controller) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Game paused'),
        content: const Text('Take a break. Your timer is paused.'),
        actions: [
          PrimaryButton(
            label: 'Resume',
            compact: true,
            onPressed: () {
              Navigator.pop(dialogContext);
              controller.resume();
            },
          ),
          const SizedBox(height: AppSpacing.xs),
          SecondaryButton(
            label: 'Restart Game',
            compact: true,
            onPressed: () {
              Navigator.pop(dialogContext);
              controller.restart();
            },
          ),
          const SizedBox(height: AppSpacing.xs),
          SecondaryButton(
            label: 'Exit to Home',
            compact: true,
            onPressed: () {
              Navigator.pop(dialogContext);
              exitToHome(context);
            },
          ),
        ],
      );
    },
  );
}

void exitToHome(BuildContext context) {
  Navigator.popUntil(
    context,
    (route) => route.settings.name == AppRoutes.home || route.isFirst,
  );
}

String formatClock(int? seconds) {
  if (seconds == null) {
    return '--:--';
  }
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${rest.toString().padLeft(2, '0')}';
}

String roundLabel(GameState state) {
  final limit = state.mode.roundLimit;
  final level = 'Level ${state.level}';
  if (limit != null) {
    return '$level  ·  ${state.mode.name}  ·  Round ${state.round} of $limit';
  }
  return '$level  ·  ${state.mode.name}  ·  Round ${state.round}';
}
