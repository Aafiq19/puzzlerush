import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/routing/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'domain/game_mode.dart';
import 'domain/game_state.dart';
import 'state/game_controller.dart';
import 'ui/screens/game_over_screen.dart';
import 'ui/screens/gameplay_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/instructions_screen.dart';
import 'ui/screens/mode_select_screen.dart';
import 'ui/screens/placeholder_screens.dart';

class PuzzleRushApp extends StatelessWidget {
  const PuzzleRushApp({super.key, this.gameController});

  /// Optional override so widget tests can inject a seeded controller.
  final GameController? gameController;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PuzzleRush',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      initialRoute: AppRoutes.home,
      onGenerateRoute: (settings) => generateRoute(
        settings,
        gameController: gameController,
      ),
    );
  }
}

Route<dynamic> generateRoute(
  RouteSettings settings, {
  GameController? gameController,
}) {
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
      final mode = _modeArg(settings);
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) {
          if (gameController != null) {
            if (gameController.state.phase == GamePhase.idle) {
              gameController.start(mode);
            }
            return ChangeNotifierProvider<GameController>.value(
              value: gameController,
              child: const GameplayScreen(),
            );
          }
          return ChangeNotifierProvider(
            create: (_) => GameController()..start(mode),
            child: const GameplayScreen(),
          );
        },
      );
    case AppRoutes.gameOver:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => GameOverScreen(
          run: settings.arguments is GameState
              ? settings.arguments as GameState
              : null,
        ),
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
