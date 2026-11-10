import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/core/theme/app_colors.dart';
import 'package:puzzlerush/core/theme/app_theme.dart';
import 'package:puzzlerush/core/theme/rush_tokens.dart';
import 'package:puzzlerush/ui/widgets/player_avatar.dart';

void main() {
  test(
    'AppColors keeps the Rush Paper solids and adds semantic soft fills',
    () {
      expect(AppColors.canvas, const Color(0xFFF4F1FA));
      expect(AppColors.surface, const Color(0xFFFFFFFF));
      expect(AppColors.ink, const Color(0xFF1C1A22));
      expect(AppColors.muted, const Color(0xFF6B6575));
      expect(AppColors.primary, const Color(0xFF5B4BFF));
      expect(AppColors.primarySoft, const Color(0xFFEEECFF));
      expect(AppColors.success, const Color(0xFF0F9F6E));
      expect(AppColors.error, const Color(0xFFD94838));
      expect(AppColors.warning, const Color(0xFFD97706));
      expect(AppColors.reward, const Color(0xFFF5A524));
      expect(AppColors.info, const Color(0xFF2F6BFF));
      expect(AppColors.border, const Color(0xFFE3DFF0));

      expect(AppColors.secondarySoft, const Color(0xFFF3E8FF));
      expect(AppColors.successSoft, const Color(0xFFE7F8F2));
      expect(AppColors.errorSoft, const Color(0xFFFFE8E4));
      expect(AppColors.rewardSoft, const Color(0xFFFFF6E4));
      expect(AppColors.infoSoft, const Color(0xFFE7EEFF));
      expect(AppColors.warningSoft, const Color(0xFFFFF3DC));
    },
  );

  test(
    'RushTokens.paper matches AppColors and uses ink for the card shadow',
    () {
      final tokens = RushTokens.paper;
      expect(tokens.primarySoft, AppColors.primarySoft);
      expect(tokens.secondarySoft, AppColors.secondarySoft);
      expect(tokens.successSoft, AppColors.successSoft);
      expect(tokens.errorSoft, AppColors.errorSoft);
      expect(tokens.rewardSoft, AppColors.rewardSoft);
      expect(tokens.infoSoft, AppColors.infoSoft);
      expect(tokens.warningSoft, AppColors.warningSoft);
      expect(tokens.reward, AppColors.reward);
      expect(tokens.cardShadow, hasLength(1));
      expect(tokens.cardShadow.single.color, AppColors.ink.withAlpha(0x14));
    },
  );

  test('RushTokens copyWith replaces only the provided fields', () {
    final next = RushTokens.paper.copyWith(
      infoSoft: const Color(0xFF0000FF),
      success: const Color(0xFF00FF00),
    );
    expect(next.infoSoft, const Color(0xFF0000FF));
    expect(next.success, const Color(0xFF00FF00));
    expect(next.errorSoft, AppColors.errorSoft);
    expect(next.primarySoft, AppColors.primarySoft);
    expect(next.numberA, AppColors.numberA);
  });

  test('RushTokens lerp interpolates colours at the midpoint', () {
    final start = RushTokens.paper;
    final end = start.copyWith(infoSoft: const Color(0xFF000000));
    final mid = start.lerp(end, 0.5);
    expect(
      mid.infoSoft,
      Color.lerp(start.infoSoft, const Color(0xFF000000), 0.5),
    );
    expect(mid.successSoft, start.successSoft);
  });

  test(
    'AppTheme.light exposes RushTokens.paper and dark still matches light',
    () {
      final light = AppTheme.light();
      final dark = AppTheme.dark();
      expect(light.extension<RushTokens>(), same(RushTokens.paper));
      expect(dark.scaffoldBackgroundColor, light.scaffoldBackgroundColor);
      expect(dark.extension<RushTokens>()!.infoSoft, AppColors.infoSoft);
      expect(light.scaffoldBackgroundColor, AppColors.canvas);
    },
  );

  test('avatar palettes use shared tokens in the same order', () {
    const palettes = [
      (AppColors.primarySoft, AppColors.primary),
      (AppColors.successSoft, AppColors.success),
      (AppColors.warningSoft, AppColors.warning),
      (AppColors.errorSoft, AppColors.error),
      (AppColors.infoSoft, AppColors.info),
      (AppColors.secondarySoft, AppColors.secondary),
    ];
    const seed = 'palette-order';
    final style = AvatarStyle.fromSeed(seed);
    final hash = seed.hashCode.abs();
    final expected = palettes[hash % palettes.length];
    expect(style.background, expected.$1);
    expect(style.accent, expected.$2);
  });
}
