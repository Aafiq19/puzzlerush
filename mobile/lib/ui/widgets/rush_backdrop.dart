import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

enum RushBackdropStyle { menu, play }

/// Full-screen illustrated background with a paper scrim.
///
/// Cards, buttons, and text stay on the existing surfaces. The scrim keeps
/// ink readable over the picture.
class RushBackdrop extends StatelessWidget {
  const RushBackdrop({
    super.key,
    required this.child,
    this.style = RushBackdropStyle.menu,
  });

  final Widget child;
  final RushBackdropStyle style;

  static const menuAsset = 'assets/images/rush_backdrop_menu.jpg';
  static const playAsset = 'assets/images/rush_backdrop_play.jpg';

  @override
  Widget build(BuildContext context) {
    final play = style == RushBackdropStyle.play;
    final width = MediaQuery.sizeOf(context).width;
    final cacheWidth = (width * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(360, 1440);
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          play ? playAsset : menuAsset,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          filterQuality: FilterQuality.medium,
          cacheWidth: cacheWidth,
        ),
        ColoredBox(
          color: AppColors.canvas.withValues(alpha: play ? 0.9 : 0.78),
        ),
        child,
      ],
    );
  }
}

class RushScaffold extends StatelessWidget {
  const RushScaffold({
    super.key,
    required this.body,
    this.style = RushBackdropStyle.menu,
    this.bottomNavigationBar,
  });

  final Widget body;
  final RushBackdropStyle style;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RushBackdrop(style: style, child: body),
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}
