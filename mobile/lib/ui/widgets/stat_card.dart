import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'rush_card.dart';

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.value,
    required this.label,
    this.wrapValue = false,
    this.tone = RushCardTone.surface,
  });

  final String value;
  final String label;
  final bool wrapValue;
  final RushCardTone tone;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        label: '$label $value',
        child: ExcludeSemantics(
          child: RushCard(
            tone: tone,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (wrapValue)
                  Text(
                    value,
                    softWrap: true,
                    maxLines: 4,
                    overflow: TextOverflow.visible,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  )
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.visible,
                  style: const TextStyle(color: AppColors.muted, height: 1.25),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ExploreTile extends StatelessWidget {
  const ExploreTile({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return RushCard(
      tone: RushCardTone.nav,
      onTap: onTap,
      semanticLabel: label,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 18,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ],
      ),
    );
  }
}
