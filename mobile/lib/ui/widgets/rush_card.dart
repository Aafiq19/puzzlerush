import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/rush_tokens.dart';

enum RushCardTone { surface, info, success, warning, reward, danger, nav }

class RushCard extends StatelessWidget {
  const RushCard({
    super.key,
    required this.child,
    this.tone = RushCardTone.surface,
    this.onTap,
    this.padding,
    this.semanticLabel,
    this.selected = false,
  });

  final Widget child;
  final RushCardTone tone;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final String? semanticLabel;
  final bool selected;

  static const _minInteractive = 48.0;

  @override
  Widget build(BuildContext context) {
    final tokens = RushTokens.of(context);
    final colors = _colorsFor(tone, tokens);
    final radius = BorderRadius.circular(AppSpacing.radiusSm);
    final borderColor = selected ? AppColors.primary : colors.border;
    final fill = selected && tone == RushCardTone.surface
        ? tokens.primarySoft
        : colors.fill;

    Widget content = AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.press),
      width: double.infinity,
      constraints: onTap == null
          ? const BoxConstraints()
          : const BoxConstraints(minHeight: _minInteractive),
      padding: padding ?? const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: radius,
        border: Border.all(color: borderColor, width: selected ? 2 : 1),
      ),
      child: child,
    );

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(onTap: onTap, borderRadius: radius, child: content),
      );
    }

    if (semanticLabel != null) {
      return Semantics(
        button: onTap != null,
        label: semanticLabel,
        selected: selected,
        onTap: onTap,
        child: ExcludeSemantics(child: content),
      );
    }
    if (onTap != null) {
      return Semantics(button: true, onTap: onTap, child: content);
    }
    return content;
  }

  static ({Color fill, Color border}) _colorsFor(
    RushCardTone tone,
    RushTokens tokens,
  ) {
    return switch (tone) {
      RushCardTone.surface => (
        fill: AppColors.surface,
        border: AppColors.border,
      ),
      RushCardTone.info => (
        fill: tokens.infoSoft,
        border: tokens.info.withValues(alpha: 0.35),
      ),
      RushCardTone.success => (
        fill: tokens.successSoft,
        border: tokens.success.withValues(alpha: 0.35),
      ),
      RushCardTone.warning => (
        fill: tokens.warningSoft,
        border: tokens.warning.withValues(alpha: 0.4),
      ),
      RushCardTone.reward => (
        fill: tokens.rewardSoft,
        border: tokens.reward.withValues(alpha: 0.45),
      ),
      RushCardTone.danger => (
        fill: tokens.errorSoft,
        border: AppColors.error.withValues(alpha: 0.4),
      ),
      RushCardTone.nav => (fill: AppColors.surface, border: AppColors.border),
    };
  }
}
