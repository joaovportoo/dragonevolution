import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../data/game_data.dart';
import '../dragon_game.dart';
import 'particle_system.dart';

class EnemyComponent extends PositionComponent
    with HasGameRef<DragonGame>, CollisionCallbacks {
  final EnemyType type;
  final int wave;
  late double hp;
  late double maxHp;
  double _hitFlashTimer = 0;

  SpriteComponent? spriteComp;

  // AI
  double _aiTimer = 0;
  Vector2 _moveDir = Vector2.zero();

  EnemyComponent({required this.type, required this.wave}) : super(anchor: Anchor.center);

  Sprite? _spriteUp;
  Sprite? _spriteDown;
  Sprite? _spriteSide;
  
  @override
  Future<void> onLoad() async {
    final sizeValue = _getSizeForType(type) * (1 + (wave - 1) * 0.1);
    size = Vector2.all(sizeValue);
    
    hp = type.hp * (1 + (wave - 1) * 0.3);
    maxHp = hp;

    String spriteName = 'enemy_slime.png';
    if (type.id == 'slime') {
      _spriteUp = await gameRef.loadSprite('enemy_slime_up.png');
      _spriteDown = await gameRef.loadSprite('enemy_slime_down.png');
      _spriteSide = await gameRef.loadSprite('enemy_slime_side.png');
      spriteName = 'enemy_slime_down.png'; // default
    } else {
      switch (type.id) {
        case 'bat': spriteName = 'enemy_bat.png'; break;
        case 'skeleton': spriteName = 'enemy_skeleton.png'; break;
        case 'golem': spriteName = 'enemy_golem.png'; break;
        case 'demon': spriteName = 'enemy_demon.png'; break;
        case 'dragon_boss': spriteName = 'enemy_dragon_boss.png'; break;
        default: break;
      }
    }

    spriteComp = SpriteComponent(
      sprite: await gameRef.loadSprite(spriteName),
      size: size,
      anchor: Anchor.center,
      position: size / 2,
    );
    add(spriteComp!);
    
    add(CircleHitbox(radius: sizeValue / 2));
  }
  
  double _animTime = 0;

  double _getSizeForType(EnemyType type) {
    if (type.id == 'dragon_boss') return 80;
    if (type.id == 'golem') return 50;
    if (type.id == 'demon') return 45;
    if (type.id == 'skeleton') return 35;
    if (type.id == 'bat') return 30;
    return 25; // slime
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (gameRef.isGameOver || gameRef.isPaused) return;

    if (_hitFlashTimer > 0) _hitFlashTimer -= dt;

    if (_hitFlashTimer > 0) {
      spriteComp?.paint.color = Colors.red.withOpacity(0.5);
    } else {
      spriteComp?.paint.color = Colors.white;
    }

    // AI
    _aiTimer -= dt;
    final toPlayer = gameRef.player.position - position;
    final dist = toPlayer.length;
    
    if (_aiTimer <= 0) {
      _aiTimer = 0.5 + Random().nextDouble() * 0.5;
      if (dist < 600) {
        _moveDir = toPlayer.normalized();
      } else {
        final r = Random().nextDouble() * pi * 2;
        _moveDir = Vector2(cos(r), sin(r));
      }
    }

    // Move
    final actualSpeed = type.speed * (1 + (wave - 1) * 0.05);
    position += _moveDir * actualSpeed * dt;

    final half = size.x / 2;
    position.x = position.x.clamp(half, DragonGame.worldWidth - half);
    position.y = position.y.clamp(half, DragonGame.worldHeight - half);

    // Look at movement direction
    if (_moveDir.x < 0 && scale.x > 0) {
      flipHorizontallyAroundCenter();
    } else if (_moveDir.x > 0 && scale.x < 0) {
      flipHorizontallyAroundCenter();
    }

    if (type.id == 'slime') {
      _animTime += dt;
      final bounce = (sin(_animTime * 12).abs() * 8);
      spriteComp?.position.y = (size.y / 2) - bounce;
      spriteComp?.scale.y = 1.0 + 0.15 * sin(_animTime * 12);
      spriteComp?.scale.x = 1.0 - 0.15 * sin(_animTime * 12);
      
      // Directional Sprite Switching
      if (_moveDir.y.abs() > _moveDir.x.abs()) {
        if (_moveDir.y < 0) {
          spriteComp?.sprite = _spriteUp;
        } else {
          spriteComp?.sprite = _spriteDown;
        }
      } else {
        spriteComp?.sprite = _spriteSide;
      }
    } else {
      _animTime += dt;
      // Slight hover/bop for other enemies to look alive
      spriteComp?.position.y = (size.y / 2) + sin(_animTime * 5) * 3;
    }

    if (hp <= 0) {
      die();
    }
  }

  void takeDamage(double amount) {
    final effectiveDamage = (amount - type.defense * 0.3).clamp(1.0, double.infinity);
    hp -= effectiveDamage;
    _hitFlashTimer = 0.15;
  }

  void die() {
    if (isRemoved) return;
    removeFromParent();
    gameRef.onEnemyKilled(this);
  }

  @override
  void render(Canvas canvas) {
    // Health bar
    if (hp < maxHp) {
      final w = size.x;
      final h = 4.0;
      final yOffset = size.y / 2 + 5;
      
      canvas.save();
      if (scale.x < 0) {
        canvas.scale(-1, 1);
      }
      // rotate it back so it stays horizontal
      canvas.rotate(-angle);
      
      canvas.drawRect(
        Rect.fromLTWH(-w/2, yOffset, w, h),
        Paint()..color = Colors.black,
      );
      canvas.drawRect(
        Rect.fromLTWH(-w/2, yOffset, w * (hp / maxHp).clamp(0.0, 1.0), h),
        Paint()..color = Colors.red,
      );
      canvas.restore();
    }
  }
}
