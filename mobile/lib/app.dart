import 'package:flutter/material.dart';

import 'core/routing/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'domain/game_mode.dart';
import 'ui/screens/gameplay_placeholder_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/instructions_screen.dart';
import 'ui/screens/mode_select_screen.dart';
import 'ui/screens/placeholder_screens.dart';

class PuzzleRushApp extends StatelessWidget {
  const PuzzleRushApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PuzzleRush',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      initialRoute: AppRoutes.home,
      onGenerateRoute: generateRoute,
    );
  }
}

Route<dynamic> generateRoute(RouteSettings settings) {
  switch (settings.name) {
    case AppRoutes.home:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HomeScreen(),
      );
    case AppRoutes.modes:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ModeSelectScreen(),
      );
    case AppRoutes.instructions:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => InstructionsScreen(mode: _modeArg(settings)),
      );
    case AppRoutes.gameplay:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => GameplayPlaceholderScreen(mode: _modeArg(settings)),
      );
    case AppRoutes.gameOver:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GameOverPlaceholderScreen(),
      );
    case AppRoutes.leaderboard:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const LeaderboardPlaceholderScreen(),
      );
    case AppRoutes.profile:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ProfilePlaceholderScreen(),
      );
    default:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HomeScreen(),
      );
  }
}

GameModeConfig _modeArg(RouteSettings settings) {
  final args = settings.arguments;
  if (args is GameModeConfig) {
    return args;
  }
  return GameModeConfig.puzzleRush;
}
