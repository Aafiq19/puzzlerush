import 'package:flutter/material.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/game_mode.dart';
import '../widgets/app_header.dart';
import '../widgets/mode_card.dart';
import '../widgets/primary_button.dart';

class ModeSelectScreen extends StatefulWidget {
  const ModeSelectScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ModeSelectScreen> createState() => _ModeSelectScreenState();
}

class _ModeSelectScreenState extends State<ModeSelectScreen> {
  GameModeConfig _selected = GameModeConfig.puzzleRush;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: 'Choose challenge',
                onBack: widget.embedded ? null : () => Navigator.pop(context),
              ),
              const Text(
                'How would you like to play?',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: ListView.separated(
                  itemCount: GameModeConfig.all.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final mode = GameModeConfig.all[index];
                    return ModeCard(
                      mode: mode,
                      selected: mode.id == _selected.id,
                      onTap: () => setState(() => _selected = mode),
                    );
                  },
                ),
              ),
              Text(
                'Selected mode: ${_selected.name}',
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpacing.xs),
              PrimaryButton(
                label: 'Continue',
                onPressed: () {
                  Navigator.pushNamed(
                    context,
                    AppRoutes.instructions,
                    arguments: _selected,
                  );
                },
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}
