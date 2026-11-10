import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';

class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.compact = false,
    this.busy = false,
    this.succeeded = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool compact;
  final bool busy;
  final bool succeeded;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  var _down = false;

  @override
  Widget build(BuildContext context) {
    final height = widget.compact
        ? AppSpacing.buttonHeightCompact
        : AppSpacing.buttonHeight;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      onTapDown: widget.onPressed == null || widget.busy || widget.succeeded
          ? null
          : (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down && !reduce ? 0.97 : 1,
        duration: AppMotion.of(context, AppMotion.press),
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: FilledButton(
            onPressed: widget.busy || widget.succeeded
                ? null
                : widget.onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              disabledBackgroundColor: widget.busy || widget.succeeded
                  ? AppColors.primary
                  : AppColors.disabledFill,
              disabledForegroundColor: widget.busy || widget.succeeded
                  ? AppColors.onPrimary
                  : AppColors.disabledInk,
              textStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: AnimatedSwitcher(
              duration: AppMotion.of(context, AppMotion.press),
              child: widget.succeeded
                  ? const Icon(
                      Icons.check_rounded,
                      key: ValueKey('ok'),
                      color: AppColors.onPrimary,
                    )
                  : widget.busy
                  ? const SizedBox(
                      key: ValueKey('busy'),
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.onPrimary,
                      ),
                    )
                  : Text(widget.label, key: ValueKey(widget.label)),
            ),
          ),
        ),
      ),
    );
  }
}
