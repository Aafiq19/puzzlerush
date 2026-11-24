import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/rush_audio.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/rush_tokens.dart';
import '../../domain/rescue_outcome.dart';
import '../../state/rescue_controller.dart';
import '../widgets/answer_card.dart';
import '../widgets/rush_backdrop.dart';
import '../widgets/app_header.dart';
import '../widgets/primary_button.dart';

class RescueScreen extends StatefulWidget {
  const RescueScreen({super.key});

  @override
  State<RescueScreen> createState() => _RescueScreenState();
}

class _RescueScreenState extends State<RescueScreen> {
  AppLifecycleListener? _lifecycle;
  late final RescueController _controller;
  late final RushAudio _audio;
  var _popped = false;
  var _soundedAnswer = false;

  @override
  void initState() {
    super.initState();
    _controller = context.read<RescueController>();
    _audio = context.read<RushAudio>();
    _controller.addListener(_onController);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _audio.continueRun();
      }
    });
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused) {
          _controller.onAppBackgrounded();
          _audio.pauseForBackground();
        } else if (state == AppLifecycleState.resumed) {
          _audio.resumeFromForeground();
        }
      },
    );
  }

  void _onController() {
    final controller = _controller;
    if (!_soundedAnswer &&
        controller.status == RescueViewStatus.answered &&
        controller.question != null) {
      _soundedAnswer = true;
      if (controller.selected == controller.question!.answer) {
        _audio.playCorrect();
      } else {
        _audio.playIncorrect();
      }
    }
    if (!controller.isSettled) {
      return;
    }
    if (controller.status == RescueViewStatus.unavailable) {
      return;
    }
    _popAfterFeedback();
  }

  Future<void> _popAfterFeedback() async {
    if (_popped) {
      return;
    }
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final delay = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 400);
    await Future<void>.delayed(delay);
    if (!mounted || _popped) {
      return;
    }
    _popped = true;
    Navigator.pop(context, _controller.outcome);
  }

  void _popNow(RescueOutcome outcome) {
    if (_popped) {
      return;
    }
    _popped = true;
    Navigator.pop(context, outcome);
  }

  @override
  void dispose() {
    _controller.removeListener(_onController);
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<RescueController>();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }
        _popNow(RescueOutcome.declined);
      },
      child: RushScaffold(
        style: RushBackdropStyle.play,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppHeader(
                  title: 'Rescue challenge',
                  onBack: () => _popNow(RescueOutcome.declined),
                ),
                Expanded(
                  child: _RescueBody(controller: controller, onFinish: _popNow),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RescueBody extends StatelessWidget {
  const _RescueBody({required this.controller, required this.onFinish});

  final RescueController controller;
  final void Function(RescueOutcome outcome) onFinish;

  @override
  Widget build(BuildContext context) {
    switch (controller.status) {
      case RescueViewStatus.unavailable:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Rescue is unavailable',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'The Fish API could not be reached and no cached puzzle is on this device. This run will end.',
              style: TextStyle(color: AppColors.muted, height: 1.4),
            ),
            const Spacer(),
            PrimaryButton(
              label: 'Continue',
              onPressed: () => onFinish(RescueOutcome.unavailable),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        );
      case RescueViewStatus.loading:
      case RescueViewStatus.ready:
      case RescueViewStatus.answered:
      case RescueViewStatus.timedOut:
        if (controller.puzzle == null || controller.question == null) {
          return Center(
            child: Semantics(
              label: 'Loading rescue puzzle',
              child: const Text('Loading rescue puzzle'),
            ),
          );
        }
        return _RescuePlay(controller: controller, onFinish: onFinish);
    }
  }
}

class _RescuePlay extends StatelessWidget {
  const _RescuePlay({required this.controller, required this.onFinish});

  final RescueController controller;
  final void Function(RescueOutcome outcome) onFinish;

  @override
  Widget build(BuildContext context) {
    final question = controller.question!;
    final puzzle = controller.puzzle!;
    final settled = controller.isSettled;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (controller.status == RescueViewStatus.ready) ...[
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: controller.progress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${controller.remainingSeconds}s',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: controller.remainingSeconds <= 2
                      ? AppColors.warning
                      : AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              boxShadow: RushTokens.of(context).cardShadow,
            ),
            child: Column(
              children: [
                Expanded(
                  child: Semantics(
                    image: true,
                    label:
                        'Fish puzzle illustration. The question text states the counts.',
                    child: ExcludeSemantics(
                      child: AnimatedOpacity(
                        opacity: 1,
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 250),
                        child: Image.memory(
                          puzzle.imageBytes,
                          fit: BoxFit.contain,
                          gaplessPlayback: true,
                          frameBuilder:
                              (context, child, frame, wasSynchronouslyLoaded) {
                                if (wasSynchronouslyLoaded || frame != null) {
                                  WidgetsBinding.instance.addPostFrameCallback((
                                    _,
                                  ) {
                                    controller.markImageReady();
                                  });
                                }
                                return child;
                              },
                          errorBuilder: (context, error, stack) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              controller.markImageFailed();
                            });
                            return const Center(
                              child: Text('Could not show the puzzle image.'),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  question.text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (settled && controller.status != RescueViewStatus.unavailable) ...[
          _RescueFeedback(controller: controller),
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: 'Continue',
            onPressed: () => onFinish(controller.outcome),
          ),
        ] else if (controller.status == RescueViewStatus.ready) ...[
          const Text(
            'Choose the correct answer',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.xs),
          _RescueAnswers(
            options: question.options,
            selected: controller.selected,
            answer: question.answer,
            enabled: true,
            onSelect: (value) {
              context.read<RushAudio>().playTap();
              controller.selectAnswer(value);
            },
          ),
        ] else ...[
          const Text(
            'Loading the puzzle image…',
            style: TextStyle(color: AppColors.muted),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}

class _RescueFeedback extends StatelessWidget {
  const _RescueFeedback({required this.controller});

  final RescueController controller;

  @override
  Widget build(BuildContext context) {
    final correct = controller.outcome == RescueOutcome.succeeded;
    final timedOut = controller.status == RescueViewStatus.timedOut;
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      child: Container(
        key: ValueKey(controller.status),
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          border: Border.all(
            color: correct ? AppColors.rush : AppColors.lifeLost,
          ),
        ),
        child: Text(
          timedOut
              ? 'Time is up. Rescue failed. This run will end.'
              : correct
              ? 'Rescue successful. You continue with 1 life.'
              : 'Rescue failed. This run will end.',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: correct ? AppColors.rush : AppColors.lifeLost,
          ),
        ),
      ),
    );
  }
}

class _RescueAnswers extends StatelessWidget {
  const _RescueAnswers({
    required this.options,
    required this.selected,
    required this.answer,
    required this.enabled,
    required this.onSelect,
  });

  final List<int> options;
  final int? selected;
  final int answer;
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
    if (selected == null) {
      return AnswerCardState.idle;
    }
    if (value == answer) {
      return AnswerCardState.correct;
    }
    if (value == selected) {
      return AnswerCardState.incorrect;
    }
    return AnswerCardState.idle;
  }
}
