import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import '../game/dragon_game.dart';
import '../game/overlays/hud_overlay.dart';
import '../game/overlays/game_over_overlay.dart';
import '../game/overlays/pause_overlay.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late DragonGame _game;

  @override
  void initState() {
    super.initState();
    _game = DragonGame();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) {
          _game.pauseGame();
        }
      },
      child: Scaffold(
        body: GameWidget<DragonGame>(
          game: _game,
          overlayBuilderMap: {
            'hud': (context, game) => HudOverlay(game: game),
            'gameOver': (context, game) => GameOverOverlay(game: game),
            'pause': (context, game) => PauseOverlay(game: game),
          },
          initialActiveOverlays: const [], // HUD added after hatching
        ),
      ),
    );
  }
}
