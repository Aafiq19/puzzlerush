import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/routing/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'data/backend/auth_repository.dart';
import 'data/backend/backend_api_client.dart';
import 'data/backend/sync_service.dart';
import 'data/backend/token_store.dart';
import 'data/fish/rescue_puzzle_repository.dart';
import 'domain/game_mode.dart';
import 'domain/game_state.dart';
import 'domain/rescue_outcome.dart';
import 'state/auth_controller.dart';
import 'state/game_controller.dart';
import 'state/leaderboard_controller.dart';
import 'state/profile_controller.dart';
import 'state/rescue_controller.dart';
import 'ui/screens/auth_screen.dart';
import 'ui/screens/game_over_screen.dart';
import 'ui/screens/gameplay_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/instructions_screen.dart';
import 'ui/screens/leaderboard_screen.dart';
import 'ui/screens/mode_select_screen.dart';
import 'ui/screens/profile_screen.dart';
import 'ui/screens/rescue_screen.dart';

class PuzzleRushApp extends StatefulWidget {
  const PuzzleRushApp({
    super.key,
    this.gameController,
    this.profileController,
    this.rescueSource,
    this.authController,
    this.syncService,
    this.backendClient,
  });

  final GameController? gameController;
  final ProfileController? profileController;
  final RescuePuzzleSource? rescueSource;
  final AuthController? authController;
  final SyncService? syncService;
  final BackendApiClient? backendClient;

  @override
  State<PuzzleRushApp> createState() => _PuzzleRushAppState();
}

class _PuzzleRushAppState extends State<PuzzleRushApp> {
  late final ProfileController _profile;
  late final bool _ownsProfile;
  late final AuthController _auth;
  late final bool _ownsAuth;
  late final BackendApiClient _backend;

  @override
  void initState() {
    super.initState();
    _ownsProfile = widget.profileController == null;
    _profile = widget.profileController ?? ProfileController.memory();
    _profile.load();
    _backend = widget.backendClient ?? BackendApiClient();
    _ownsAuth = widget.authController == null;
    _auth =
        widget.authController ??
        AuthController(
          AuthRepository(api: _backend, store: MemoryTokenStore()),
        );
    _auth.load();
  }

  @override
  void dispose() {
    if (_ownsProfile) {
      _profile.dispose();
    }
    if (_ownsAuth) {
      _auth.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ProfileController>.value(value: _profile),
        ChangeNotifierProvider<AuthController>.value(value: _auth),
        Provider<RescuePuzzleSource?>.value(value: widget.rescueSource),
        Provider<SyncService?>.value(value: widget.syncService),
        Provider<BackendApiClient>.value(value: _backend),
      ],
      child: MaterialApp(
        title: 'PuzzleRush',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        initialRoute: AppRoutes.home,
        onGenerateRoute: (settings) => generateRoute(
          settings,
          gameController: widget.gameController,
          rescueSource: widget.rescueSource,
          backendClient: _backend,
        ),
      ),
    );
  }
}

Route<dynamic> generateRoute(
  RouteSettings settings, {
  GameController? gameController,
  RescuePuzzleSource? rescueSource,
  BackendApiClient? backendClient,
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
        builder: (_) => ChangeNotifierProvider(
          create: (_) =>
              LeaderboardController(backendClient ?? BackendApiClient())
                ..load(),
          child: const LeaderboardScreen(),
        ),
      );
    case AppRoutes.signIn:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AuthScreen(),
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
