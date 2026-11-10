import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/rush_audio.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../state/auth_controller.dart';
import '../../state/profile_controller.dart';
import '../widgets/app_header.dart';
import '../widgets/rush_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileController>();
    final auth = context.watch<AuthController>();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            children: [
              AppHeader(
                title: 'Settings',
                onBack: () => Navigator.pop(context),
              ),
              Expanded(
                child: ListView(
                  children: [
                    const _SectionTitle('Game preferences'),
                    RushCard(
                      tone: RushCardTone.surface,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xxs,
                      ),
                      child: Column(
                        children: [
                          SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            secondary: const Icon(
                              Icons.vibration_rounded,
                              color: AppColors.primary,
                            ),
                            title: const Text('Haptic feedback'),
                            value: profile.stats.hapticsEnabled,
                            onChanged: profile.setHapticsEnabled,
                          ),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            secondary: const Icon(
                              Icons.motion_photos_off_rounded,
                              color: AppColors.primary,
                            ),
                            title: const Text('Reduce motion'),
                            subtitle: const Text(
                              'Shortens animations. Also follows the system setting.',
                            ),
                            value: profile.stats.reduceMotion,
                            onChanged: profile.setReduceMotion,
                          ),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            secondary: const Icon(
                              Icons.music_note_rounded,
                              color: AppColors.primary,
                            ),
                            title: const Text('Music'),
                            subtitle: const Text(
                              'Background music during gameplay and rescue.',
                            ),
                            value: profile.stats.musicEnabled,
                            onChanged: (value) {
                              context.read<RushAudio>().setMusicEnabled(value);
                              profile.setMusicEnabled(value);
                            },
                          ),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            secondary: const Icon(
                              Icons.volume_up_rounded,
                              color: AppColors.primary,
                            ),
                            title: const Text('Sound effects'),
                            subtitle: const Text(
                              'Sounds for taps, answers and game events.',
                            ),
                            value: profile.stats.sfxEnabled,
                            onChanged: (value) {
                              context.read<RushAudio>().setSfxEnabled(value);
                              profile.setSfxEnabled(value);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const _SectionTitle('Account'),
                    RushCard(
                      tone: RushCardTone.surface,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Username'),
                        subtitle: Text(
                          auth.isSignedIn
                              ? auth.accountLabel
                              : 'Guest — scores stay on this device',
                          softWrap: true,
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const _SectionTitle('About'),
                    const RushCard(
                      tone: RushCardTone.surface,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PuzzleRush',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          SizedBox(height: AppSpacing.xxs),
                          Text(
                            'Version $appVersion',
                            style: TextStyle(color: AppColors.muted),
                          ),
                          Divider(
                            height: AppSpacing.md,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          Text(
                            'A local math quiz with an optional last-life Fish rescue and FastAPI leaderboard.',
                            style: TextStyle(
                              color: AppColors.muted,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    );
  }
}
