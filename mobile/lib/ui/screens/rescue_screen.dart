import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/rescue_outcome.dart';
import '../../state/rescue_controller.dart';
import '../widgets/answer_card.dart';
import '../widgets/app_header.dart';
import '../widgets/primary_button.dart';

class RescueScreen extends StatelessWidget {
  const RescueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<RescueController>();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }
        Navigator.pop(context, RescueOutcome.declined);
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppHeader(
                  title: 'Rescue challenge',
                  onBack: () {
                    Navigator.pop(context, RescueOutcome.declined);
                  },
                ),
                Expanded(child: _RescueBody(controller: controller)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RescueBody extends StatelessWidget {
  const _RescueBody({required this.controller});

  final RescueController controller;

  @override
  Widget build(BuildContext context) {
    switch (controller.status) {
      case RescueViewStatus.loading:
        return Center(
          child: Semantics(
            label: 'Loading rescue puzzle',
            child: const CircularProgressIndicator(color: AppColors.rush),
          ),
        );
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
              onPressed: () {
                Navigator.pop(context, RescueOutcome.unavailable);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        );
      case RescueViewStatus.ready:
      case RescueViewStatus.answered:
        final question = controller.question!;
        final puzzle = controller.puzzle!;
        final answered = controller.status == RescueViewStatus.answered;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppSpacing.radius),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Semantics(
                        image: true,
                        label:
                            'Fish puzzle illustration. The question text states the counts.',
                        child: ExcludeSemantics(
                          child: Image.memory(
                            puzzle.imageBytes,
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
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
            if (answered) ...[
              _RescueFeedback(controller: controller),
              const SizedBox(height: AppSpacing.sm),
              PrimaryButton(
                label: 'Continue',
                onPressed: () {
                  Navigator.pop(context, controller.outcome);
                },
              ),
            ] else ...[
              const Text(
                'Choose the correct answer',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: AppSpacing.xs),
              _RescueAnswers(
                options: question.options,
                enabled: true,
                onSelect: controller.selectAnswer,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
          ],
        );
    }
  }
}

class _RescueFeedback extends StatelessWidget {
  const _RescueFeedback({required this.controller});

  final RescueController controller;

  @override
  Widget build(BuildContext context) {
    final correct = controller.outcome == RescueOutcome.succeeded;
    return Container(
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
        correct
            ? 'Rescue successful. You continue with 1 life.'
            : 'Rescue failed. This run will end.',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: correct ? AppColors.rush : AppColors.lifeLost,
        ),
      ),
    );
  }
}

class _RescueAnswers extends StatelessWidget {
  const _RescueAnswers({
    required this.options,
    required this.enabled,
    required this.onSelect,
  });

  final List<int> options;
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
}
