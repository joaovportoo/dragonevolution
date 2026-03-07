import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../dragon_game.dart';
import 'enemy.dart';
import 'player.dart';
import 'particle_system.dart';

class Projectile extends PositionComponent
    with HasGameRef<DragonGame>, CollisionCallbacks {
  final Vector2 direction;
  final double damage;
  final double speed;
  final bool isEnemy;
  final bool isFireball;
  double _lifeTimer = 3.0;
  double _trailTimer = 0;
  double _pulseTime = 0;
  final double _baseSize;

  SpriteComponent? spriteComp;

  Projectile({
    required Vector2 position,
    required this.direction,
    required this.damage,
    required this.speed,
    this.isEnemy = false,
    this.isFireball = false,
  }) : _baseSize = isFireball ? 22 : 15,
       super(
    position: position,
    size: Vector2.all(isFireball ? 22 : 15),
    anchor: Anchor.center,
  );

  @override
  Future<void> onLoad() async {
    final spriteName = isFireball ? 'projectile_fireball.png' : 'projectile_generic.png';
    spriteComp = SpriteComponent(
      sprite: await gameRef.loadSprite(spriteName),
      size: size,
    );
    add(spriteComp!);

    add(CircleHitbox(radius: size.x / 2));
    angle = atan2(direction.y, direction.x) + pi / 2;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (gameRef.isGameOver || gameRef.isPaused) return;

    position += direction * speed * dt;
    _lifeTimer -= dt;

    if (_lifeTimer <= 0) {
      if (isFireball) {
        gameRef.world.add(BurstParticle(
          pos: position.clone(),
          color: const Color(0xFFFF6600),
          count: 6,
        ));
      }
      removeFromParent();
      return;
    }

    if (isFireball) {
      // Pulse size
      _pulseTime += dt * 12;
      final pulse = 1.0 + sin(_pulseTime) * 0.15;
      final s = _baseSize * pulse;
      size = Vector2.all(s);
      spriteComp?.size = size;

      // Spawn trail particles
      _trailTimer += dt;
      if (_trailTimer >= 0.035) {
        _trailTimer = 0;
        gameRef.world.add(FireTrailParticle(pos: position.clone()));
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (isFireball) {
      // Outer glow
      canvas.drawCircle(
        Offset(size.x / 2, size.y / 2),
        size.x * 0.9,
        Paint()
          ..color = const Color(0xFFFF6600).withOpacity(0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      // Inner core glow
      canvas.drawCircle(
        Offset(size.x / 2, size.y / 2),
        size.x * 0.35,
        Paint()
          ..color = const Color(0xFFFFEE88).withOpacity(0.6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);

    if (isEnemy && other is PlayerDragon) {
      if (other.isDashing) return;
      gameRef.onPlayerHit(damage);
      other.onHit();
      _explode();
      removeFromParent();
    } else if (!isEnemy && other is EnemyComponent) {
      other.takeDamage(damage);
      _explode();
      removeFromParent();
    }
  }

  void _explode() {
    if (isFireball) {
      gameRef.world.add(BurstParticle(
        pos: position.clone(),
        color: const Color(0xFFFF8800),
        count: 12,
      ));
    }
  }
}
