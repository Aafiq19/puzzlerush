import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/rush_audio.dart';
import 'core/routing/app_routes.dart';
import 'core/theme/app_motion.dart';
import 'core/theme/app_theme.dart';
import 'data/api/auth_repository.dart';
import 'data/api/backend_api_client.dart';
import 'data/api/sync_service.dart';
import 'data/api/token_store.dart';
import 'data/fish/rescue_puzzle_repository.dart';
import 'domain/game_level.dart';
import 'domain/game_mode.dart';
import 'domain/game_state.dart';
import 'domain/owner_keys.dart';
import 'domain/rescue_outcome.dart';
import 'state/auth_controller.dart';
import 'state/game_controller.dart';
import 'state/hub_tab_controller.dart';
import 'state/leaderboard_controller.dart';
import 'state/profile_controller.dart';
import 'state/rescue_controller.dart';
import 'state/run_completion.dart';
import 'ui/screens/forgot_password_screen.dart';
import 'ui/screens/game_over_screen.dart';
import 'ui/screens/gameplay_screen.dart';
import 'ui/screens/hub_shell.dart';
import 'ui/screens/instructions_screen.dart';
import 'ui/screens/leaderboard_screen.dart';
import 'ui/screens/login_screen.dart';
import 'ui/screens/profile_screen.dart';
import 'ui/screens/register_screen.dart';
import 'ui/screens/reset_password_screen.dart';
import 'ui/screens/rescue_screen.dart';
import 'ui/screens/settings_screen.dart';

class PuzzleRushApp extends StatefulWidget {
  const PuzzleRushApp({
    super.key,
    this.gameController,
    this.profileController,
    this.rescueSource,
    this.authController,
    this.syncService,
    this.backendClient,
    this.onRunFinished,
    this.rescueTickerFactory,
    this.audio,
  });

  final GameController? gameController;
  final ProfileController? profileController;
  final RescuePuzzleSource? rescueSource;
  final AuthController? authController;
  final SyncService? syncService;
  final BackendApiClient? backendClient;
  final RunCompletionHandler? onRunFinished;
  final TickerFactory? rescueTickerFactory;
  final RushAudio? audio;

  @override
  State<PuzzleRushApp> createState() => _PuzzleRushAppState();
}

class _PuzzleRushAppState extends State<PuzzleRushApp> {
  late final ProfileController _profile;
  late final bool _ownsProfile;
  late final AuthController _auth;
  late final bool _ownsAuth;
  late final BackendApiClient _backend;
  late final HubTabController _hub;
  late final RushAudio _audio;
  AudioplayersBackend? _players;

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
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
    _auth.load();
    _hub = HubTabController();
    if (widget.audio == null) {
      _players = AudioplayersBackend();
      _audio = RushAudio(_players!);
    } else {
      _audio = widget.audio!;
    }
    _profile.addListener(_syncAudioPrefs);
    _syncAudioPrefs();
  }

  void _syncAudioPrefs() {
    _audio.setMusicEnabled(_profile.stats.musicEnabled);
    _audio.setSfxEnabled(_profile.stats.sfxEnabled);
  }

  void _onAuthChanged() {
    unawaited(_profile.setActiveOwner(_auth.ownerKey));
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _profile.removeListener(_syncAudioPrefs);
    unawaited(_players?.dispose());
    if (_ownsProfile) {
      _profile.dispose();
    }
    if (_ownsAuth) {
      _auth.dispose();
    }
    _hub.dispose();
    super.dispose();
  }

  Future<void> _defaultRunCompletion(
    GameState snapshot, {
    String ownerKey = OwnerKeys.guest,
  }) async {
    final result = await _profile.recordRun(snapshot, ownerKey: ownerKey);
    await widget.syncService?.onGameOver(result);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ProfileController>.value(value: _profile),
        ChangeNotifierProvider<AuthController>.value(value: _auth),
        ChangeNotifierProvider<HubTabController>.value(value: _hub),
        Provider<RescuePuzzleSource?>.value(value: widget.rescueSource),
        Provider<SyncService?>.value(value: widget.syncService),
        Provider<BackendApiClient>.value(value: _backend),
        Provider<RunCompletionHandler>.value(
          value: widget.onRunFinished ?? _defaultRunCompletion,
        ),
        Provider<RushAudio>.value(value: _audio),
      ],
      child: MaterialApp(
        title: 'PuzzleRush',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        builder: (context, child) {
          final reduce = context.watch<ProfileController>().stats.reduceMotion;
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations:
                  MediaQuery.disableAnimationsOf(context) || reduce,
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
        initialRoute: AppRoutes.home,
        onGenerateRoute: (settings) => generateRoute(
          settings,
          gameController: widget.gameController,
          rescueSource: widget.rescueSource,
          backendClient: _backend,
          rescueTickerFactory: widget.rescueTickerFactory,
          runOwnerKey: _auth.ownerKey,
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
  TickerFactory? rescueTickerFactory,
  String runOwnerKey = OwnerKeys.guest,
}) {
  switch (settings.name) {
    case AppRoutes.home:
      return _fade<void>(settings, const HubShell());
    case AppRoutes.modes:
      return _fade<void>(settings, const HubShell());
    case AppRoutes.instructions:
      final instructions = _playArg(settings);
      return _fade<void>(
        settings,
        InstructionsScreen(
          mode: instructions.mode,
          level: instructions.level,
        ),
      );
    case AppRoutes.gameplay:
      final play = _playArg(settings);
      final mode = play.mode;
      if (mode.startingLives != null) {
        final prefetch = rescueSource?.prefetch();
        if (prefetch != null) {
          unawaited(prefetch);
        }
      }
      return _fade<void>(
        settings,
        Builder(
          builder: (_) {
            if (gameController != null) {
              if (gameController.state.phase == GamePhase.idle) {
                gameController.start(
                  mode,
                  ownerKey: runOwnerKey,
                  level: play.level,
                );
              }
              return ChangeNotifierProvider<GameController>.value(
                value: gameController,
                child: const GameplayScreen(),
              );
            }
            return ChangeNotifierProvider(
              create: (_) =>
                  GameController()..start(
                    mode,
                    ownerKey: runOwnerKey,
                    level: play.level,
                  ),
              child: const GameplayScreen(),
            );
          },
        ),
      );
    case AppRoutes.rescue:
      return _fade<RescueOutcome>(
        settings,
        ChangeNotifierProvider(
          create: (_) => RescueController(
            source: rescueSource,
            tickerFactory: rescueTickerFactory,
          )..load(),
          child: const RescueScreen(),
        ),
      );
    case AppRoutes.gameOver:
      return _fade<void>(
        settings,
        GameOverScreen(
          run: settings.arguments is GameState
              ? settings.arguments as GameState
              : null,
        ),
      );
    case AppRoutes.leaderboard:
      return _fade<void>(
        settings,
        ChangeNotifierProvider(
          create: (_) =>
              LeaderboardController(backendClient ?? BackendApiClient())
                ..load(),
          child: const LeaderboardScreen(),
        ),
      );
    case AppRoutes.signIn:
      return _fade<void>(settings, const LoginScreen());
    case AppRoutes.register:
      return _fade<void>(settings, const RegisterScreen());
    case AppRoutes.forgotPassword:
      return _fade<void>(settings, const ForgotPasswordScreen());
    case AppRoutes.resetPassword:
      return _fade<void>(settings, const ResetPasswordScreen());
    case AppRoutes.settings:
      return _fade<void>(settings, const SettingsScreen());
    case AppRoutes.profile:
      return _fade<void>(settings, const ProfileScreen());
    default:
      return _fade<void>(settings, const HubShell());
  }
}

Route<T> _fade<T>(RouteSettings settings, Widget child) {
  return PageRouteBuilder<T>(
    settings: settings,
    pageBuilder: (context, animation, secondary) => child,
    transitionDuration: AppMotion.page,
    transitionsBuilder: (context, animation, secondary, page) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return page;
      }
      return FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.03),
            end: Offset.zero,
          ).chain(CurveTween(curve: AppMotion.curve)).animate(animation),
          child: page,
        ),
      );
    },
  );
}

PlaySelection _playArg(RouteSettings settings) {
  final args = settings.arguments;
  if (args is PlaySelection) {
    return PlaySelection(
      mode: args.mode,
      level: GameLevel.clamp(args.level),
    );
  }
  if (args is GameModeConfig) {
    return PlaySelection(mode: args);
  }
  return const PlaySelection(mode: GameModeConfig.puzzleRush);
}
