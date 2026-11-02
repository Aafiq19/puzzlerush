import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/routing/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'data/fish/rescue_puzzle_repository.dart';
import 'domain/game_mode.dart';
import 'domain/game_state.dart';
import 'domain/rescue_outcome.dart';
import 'state/game_controller.dart';
import 'state/profile_controller.dart';
import 'state/rescue_controller.dart';
import 'ui/screens/game_over_screen.dart';
import 'ui/screens/gameplay_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/instructions_screen.dart';
import 'ui/screens/mode_select_screen.dart';
import 'ui/screens/placeholder_screens.dart';
import 'ui/screens/profile_screen.dart';
import 'ui/screens/rescue_screen.dart';

class PuzzleRushApp extends StatefulWidget {
  const PuzzleRushApp({
    super.key,
    this.gameController,
    this.profileController,
    this.rescueSource,
  });

  final GameController? gameController;
  final ProfileController? profileController;
  final RescuePuzzleSource? rescueSource;

  @override
  State<PuzzleRushApp> createState() => _PuzzleRushAppState();
}

class _PuzzleRushAppState extends State<PuzzleRushApp> {
  late final ProfileController _profile;
  late final bool _ownsProfile;

  @override
  void initState() {
    super.initState();
    _ownsProfile = widget.profileController == null;
    _profile = widget.profileController ?? ProfileController.memory();
    _profile.load();
  }

  @override
  void dispose() {
    if (_ownsProfile) {
      _profile.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ProfileController>.value(
      value: _profile,
      child: Provider<RescuePuzzleSource?>.value(
        value: widget.rescueSource,
        child: MaterialApp(
          title: 'PuzzleRush',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark(),
          initialRoute: AppRoutes.home,
          onGenerateRoute: (settings) => generateRoute(
            settings,
            gameController: widget.gameController,
            rescueSource: widget.rescueSource,
          ),
        ),
      ),
    );
  }
}

Route<dynamic> generateRoute(
  RouteSettings settings, {
  GameController? gameController,
  RescuePuzzleSource? rescueSource,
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
      if (mode.startingLives != null) {
        final prefetch = rescueSource?.prefetch();
        if (prefetch != null) {
          unawaited(prefetch);
        }
      }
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
    case AppRoutes.rescue:
      return MaterialPageRoute<RescueOutcome>(
        settings: settings,
        builder: (_) => ChangeNotifierProvider(
          create: (_) => RescueController(source: rescueSource)..load(),
          child: const RescueScreen(),
        ),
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
        builder: (_) => const ProfileScreen(),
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
