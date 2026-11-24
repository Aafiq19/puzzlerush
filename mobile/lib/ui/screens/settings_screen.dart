import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/rush_audio.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/api/sync_service.dart';
import '../../state/auth_controller.dart';
import '../../state/profile_controller.dart';
import '../widgets/app_header.dart';
import '../widgets/rush_backdrop.dart';
import '../widgets/danger_button.dart';
import '../widgets/rush_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileController>();
    final auth = context.watch<AuthController>();
    return RushScaffold(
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
                    if (auth.isSignedIn) ...[
                      const SizedBox(height: AppSpacing.md),
                      const _SectionTitle('Danger zone'),
                      RushCard(
                        tone: RushCardTone.surface,
                        child: DangerButton(
                          label: 'Delete account',
                          icon: Icons.delete_forever_rounded,
                          onPressed: () => _confirmDelete(context),
                        ),
                      ),
                    ],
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

Future<void> _confirmDelete(BuildContext context) async {
  final deleted = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => const _DeleteAccountDialog(),
  );
  if (deleted == true && context.mounted) {
    Navigator.pop(context);
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_password.text.trim().length < 8) {
      setState(() => _error = 'Enter your current password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = context.read<AuthController>();
    final sync = context.read<SyncService?>();
    final profile = context.read<ProfileController>();
    await sync?.blockFlush();
    final result = await auth.deleteAccount(_password.text);
    if (!mounted) {
      return;
    }
    if (!result.ok) {
      sync?.unblockFlush();
      setState(() {
        _busy = false;
        _error = result.message;
      });
      return;
    }
    final ownerKey = auth.ownerKey;
    try {
      await profile.deleteOwnedResults(ownerKey);
      await sync?.discardOwner(ownerKey);
    } catch (_) {
      try {
        await profile.deleteOwnedResults(ownerKey);
        await sync?.discardOwner(ownerKey);
      } catch (_) {}
    } finally {
      await auth.signOut();
    }
    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Delete account'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'This permanently deletes the account, cloud scores, recovery email, and this account\u2019s game history on this device. Guest scores and device settings stay.',
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _password,
            obscureText: true,
            enabled: !_busy,
            decoration: const InputDecoration(labelText: 'Current password'),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(_error!, style: const TextStyle(color: AppColors.error)),
          ],
          const SizedBox(height: AppSpacing.sm),
          DangerButton(
            label: 'Delete account',
            compact: true,
            busy: _busy,
            onPressed: _busy ? null : _submit,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
      ],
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
