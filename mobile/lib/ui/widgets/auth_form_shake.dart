import 'dart:math';

import 'package:flutter/material.dart';

/// One horizontal shake when [error] changes to a new non-null message.
class AuthFormShake extends StatefulWidget {
  const AuthFormShake({
    super.key,
    required this.error,
    required this.signal,
    required this.child,
  });

  final String? error;
  final int signal;
  final Widget child;

  @override
  State<AuthFormShake> createState() => _AuthFormShakeState();
}

class _AuthFormShakeState extends State<AuthFormShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didUpdateWidget(covariant AuthFormShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.error;
    final changed =
        next != oldWidget.error || widget.signal != oldWidget.signal;
    if (next == null || !changed) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final reduce = MediaQuery.disableAnimationsOf(context);
        final t = _controller.value;
        final dx = reduce ? 0.0 : sin(t * pi * 4) * 6 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}
