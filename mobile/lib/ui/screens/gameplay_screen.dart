import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/game_state.dart';
import '../../domain/rescue_outcome.dart';
import '../../data/backend/sync_service.dart';
import '../../state/game_controller.dart';
import '../../state/profile_controller.dart';
import '../widgets/answer_card.dart';
import '../widgets/app_header.dart';
import '../widgets/primary_button.dart';
import '../widgets/secondary_button.dart';
import '../widgets/status_chips.dart';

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

  @override
  void initState() {
    super.initState();
    _controller = context.read<GameController>();
    _controller.addListener(_onController);
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused) {
          _controller.pauseFromLifecycle();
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
    if (phase == GamePhase.gameOver && !_openedGameOver) {
      _openedGameOver = true;
      final snapshot = controller.state;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) {
          return;
        }
        final result = await context.read<ProfileController>().recordRun(
          snapshot,
        );
        if (!mounted) {
          return;
        }
        await context.read<SyncService?>()?.onGameOver(result);
        if (!mounted) {
          return;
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

    return Scaffold(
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
                  color: AppColors.onCanvas,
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
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radius),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Center(
                    child: Text(
                      puzzle?.prompt ?? '',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (feedback || offeringRescue) ...[
                _FeedbackPanel(state: state),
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
                  onSelect: controller.selectAnswer,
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

class _FeedbackPanel extends StatelessWidget {
  const _FeedbackPanel({required this.state});

  final GameState state;

  @override
  Widget build(BuildContext context) {
    final correct = state.lastAnswerCorrect == true;
    final points = state.lastPointsAwarded ?? 0;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          border: Border.all(
            color: correct ? AppColors.rush : AppColors.lifeLost,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              correct ? 'Correct answer!' : 'Incorrect answer',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: correct ? AppColors.rush : AppColors.lifeLost,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            if (state.lastSelected != null)
              Text('You chose ${state.lastSelected}.'),
            if (!correct && state.puzzle != null)
              Text('Correct answer ${state.puzzle!.answer}.'),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              correct ? '+$points points' : 'Score unchanged. Combo reset.',
              style: const TextStyle(color: AppColors.muted),
            ),
          ],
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
  if (limit != null) {
    return '${state.mode.name}  ·  Round ${state.round} of $limit';
  }
  return '${state.mode.name}  ·  Round ${state.round}';
}
