import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class WrappingName extends StatelessWidget {
  const WrappingName({
    super.key,
    required this.text,
    this.style,
    this.textAlign = TextAlign.center,
    this.maxLines = 4,
    this.overflow = TextOverflow.visible,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final int maxLines;
  final TextOverflow overflow;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: textAlign,
      softWrap: true,
      maxLines: maxLines,
      overflow: overflow,
      style:
          style ??
          const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            height: 1.2,
            color: AppColors.ink,
          ),
    );
  }
}
