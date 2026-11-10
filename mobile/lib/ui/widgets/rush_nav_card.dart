import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'rush_card.dart';

class RushNavCard extends StatelessWidget {
  const RushNavCard({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.icon,
    this.tone = RushCardTone.nav,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback onTap;
  final RushCardTone tone;

  Color get _accent {
    return switch (tone) {
      RushCardTone.reward => AppColors.gold,
      RushCardTone.info => AppColors.info,
      RushCardTone.success => AppColors.success,
      RushCardTone.danger => AppColors.error,
      RushCardTone.warning => AppColors.warning,
      RushCardTone.surface || RushCardTone.nav => AppColors.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    return RushCard(
      tone: tone,
      onTap: onTap,
      semanticLabel: subtitle == null ? title : '$title. $subtitle',
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 18,
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: _accent),
            const SizedBox(width: AppSpacing.xs),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ],
      ),
    );
  }
}
