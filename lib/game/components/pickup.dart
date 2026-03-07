import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../data/game_data.dart';
import '../../data/game_state.dart';
import '../dragon_game.dart';
import 'player.dart';
import 'particle_system.dart';

enum PickupType { energy, pearl, health, relic, evolutionOrb }

class PickupComponent extends PositionComponent
    with HasGameRef<DragonGame>, CollisionCallbacks {
  final PickupType type;
  final String? relicId;
  double _bobTimer = 0;
  double _baseY = 0;
  double _glowTimer = 0;

  PickupComponent({required this.type, this.relicId})
      : super(
          size: Vector2.all(
            type == PickupType.evolutionOrb ? 28 : (type == PickupType.relic ? 20 : 16),
          ),
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    _baseY = position.y;
    add(CircleHitbox(radius: type == PickupType.evolutionOrb ? 14 : (type == PickupType.relic ? 10 : 8)));
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (gameRef.isGameOver || gameRef.isPaused) return;

    // Bob animation
    _bobTimer += dt * 3;
    _glowTimer += dt;
    position.y = _baseY + 3 * sin(_bobTimer);

    // Magnet effect
    final magnetLevel = GameState.instance.getSkillLevel('dragon_magnet');
    if (magnetLevel > 0) {
      final dist = position.distanceTo(gameRef.player.position);
      if (dist < 80 + magnetLevel * 30) {
        final dir = (gameRef.player.position - position).normalized();
        position += dir * 100 * dt;
      }
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    if (other is PlayerDragon) {
      _collect();
    }
    super.onCollisionStart(intersectionPoints, other);
  }

  void _collect() {
    switch (type) {
      case PickupType.energy:
        gameRef.attributes.xp += 5;
        while (gameRef.attributes.tryLevelUp()) {
          gameRef.world.add(BurstParticle(
            pos: gameRef.player.position.clone(),
            color: const Color(0xFFFBBF24),
            count: 20,
          ));
        }
        break;
      case PickupType.pearl:
        gameRef.sessionCoins++;
        GameState.instance.updateQuestProgress('collect_20', 1);
        break;
      case PickupType.health:
        gameRef.attributes.hp = (gameRef.attributes.hp + 20)
            .clamp(0, gameRef.attributes.maxHp);
        break;
      case PickupType.relic:
        if (relicId != null) {
          gameRef.onRelicCollected(relicId!);
        }
        break;
      case PickupType.evolutionOrb:
        gameRef.onEvolutionOrbCollected();
        break;
    }

    gameRef.world.add(BurstParticle(
      pos: position.clone(),
      color: _getColor(),
      count: type == PickupType.relic ? 12 : 6,
    ));
    removeFromParent();
  }

  Color _getColor() {
    switch (type) {
      case PickupType.energy:
        return const Color(0xFFFBBF24);
      case PickupType.pearl:
        return const Color(0xFFA855F7);
      case PickupType.health:
        return const Color(0xFF22C55E);
      case PickupType.relic:
        if (relicId != null) {
          final relic = allRelics.where((r) => r.id == relicId).firstOrNull;
          if (relic != null) return Color(getRelicColor(relic.rarity));
        }
        return const Color(0xFFF59E0B);
      case PickupType.evolutionOrb:
        return const Color(0xFFFFD700);
    }
  }

  @override
  void render(Canvas canvas) {
    final color = _getColor();
    final center = Offset(size.x / 2, size.y / 2);

    if (type == PickupType.relic) {
      // Animated pulsing glow for relics
      final pulse = 1.0 + sin(_glowTimer * 4) * 0.3;

      // Outer glow
      final glowPaint = Paint()
        ..color = color.withAlpha((80 * pulse).toInt())
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
      canvas.drawCircle(center, 14 * pulse, glowPaint);

      // Diamond shape for relic
      final path = Path();
      path.moveTo(center.dx, center.dy - 8); // top
      path.lineTo(center.dx + 6, center.dy); // right
      path.lineTo(center.dx, center.dy + 8); // bottom
      path.lineTo(center.dx - 6, center.dy); // left
      path.close();

      canvas.drawPath(path, Paint()..color = color);

      // Inner shine
      canvas.drawCircle(
        Offset(center.dx - 1, center.dy - 2),
        3,
        Paint()..color = Colors.white.withAlpha(180),
      );
    } else if (type == PickupType.evolutionOrb) {
      // Evolution orb: pulsing golden star/orb
      final pulse = 1.0 + sin(_glowTimer * 3) * 0.4;

      // Outer glow (large, dramatic)
      canvas.drawCircle(
        center,
        18 * pulse,
        Paint()
          ..color = const Color(0xFFFFD700).withAlpha((60 * pulse).toInt())
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      );

      // Mid ring
      canvas.drawCircle(
        center,
        10 * pulse,
        Paint()
          ..color = const Color(0xFFFFAA00).withAlpha((120 * pulse).toInt())
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );

      // Star shape
      final starPath = Path();
      for (int i = 0; i < 5; i++) {
        final outerAngle = -pi / 2 + (i * 2 * pi / 5);
        final innerAngle = outerAngle + pi / 5;
        final outerR = 9.0 * pulse;
        final innerR = 4.0 * pulse;
        if (i == 0) {
          starPath.moveTo(
            center.dx + outerR * cos(outerAngle),
            center.dy + outerR * sin(outerAngle),
          );
        } else {
          starPath.lineTo(
            center.dx + outerR * cos(outerAngle),
            center.dy + outerR * sin(outerAngle),
          );
        }
        starPath.lineTo(
          center.dx + innerR * cos(innerAngle),
          center.dy + innerR * sin(innerAngle),
        );
      }
      starPath.close();
      canvas.drawPath(starPath, Paint()..color = const Color(0xFFFFD700));

      // Hot core
      canvas.drawCircle(
        center,
        4,
        Paint()..color = Colors.white.withAlpha(220),
      );
    } else {
      // Glow
      final glowPaint = Paint()
        ..color = color.withAlpha(76)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(center, 10, glowPaint);

      // Body
      canvas.drawCircle(center, 5, Paint()..color = color);

      // Shine
      canvas.drawCircle(
        Offset(center.dx - 1, center.dy - 1),
        2,
        Paint()..color = Colors.white.withAlpha(153),
      );
    }
  }
}
