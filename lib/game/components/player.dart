import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/sprite.dart';
import 'package:flutter/material.dart';
import '../../data/game_data.dart';
import '../dragon_game.dart';
import 'enemy.dart';

enum DragonStage {
  hatchling, young, adult, elder, ancient,
}

DragonStage getStageForLevel(int level) {
  if (level >= 10) return DragonStage.ancient;
  if (level >= 8) return DragonStage.elder;
  if (level >= 5) return DragonStage.adult;
  if (level >= 3) return DragonStage.young;
  return DragonStage.hatchling;
}

double getSizeForStage(DragonStage stage) {
  switch (stage) {
    case DragonStage.hatchling: return 64;
    case DragonStage.young: return 72;
    case DragonStage.adult: return 84;
    case DragonStage.elder: return 96;
    case DragonStage.ancient: return 112;
  }
}

/// Animation action state
enum AnimAction { idle, idle2, walk, run, jump, attackClaw, attackTail, fireball, evolving, hatching }

/// Direction row in sprite sheet (4 rows = 4 directions)
enum AnimDirection { down, left, right, up }

class PlayerDragon extends PositionComponent
    with HasGameRef<DragonGame>, CollisionCallbacks {
  Vector2 facingDirection = Vector2(0, 1); // Start facing down
  double _hitFlashTimer = 0;

  SpriteComponent? spriteComp;

  bool isAttacking = false;
  double _attackAnimTimer = 0;
  static const double attackAnimDuration = 0.45;

  bool isDashing = false;
  double _dashTimer = 0;
  Vector2 _dashDirection = Vector2.zero();
  static const double dashSpeed = 500;

  bool isBreathingFire = false;
  double _fireBreathTimer = 0;
  static const double fireBreathDuration = 0.7;

  bool isJumping = false;
  double _jumpTimer = 0;
  static const double jumpDuration = 0.5;

  // ── Sprite sheet animation system ─────────────────────
  final Map<AnimAction, SpriteSheet> _sheets = {};
  final Map<AnimAction, int> _sheetCols = {};
  final Map<AnimAction, int> _sheetRows = {};

  AnimAction _currentAction = AnimAction.idle;
  AnimDirection _currentDir = AnimDirection.down;
  double _animTimer = 0;
  int _animFrame = 0;
  bool _useAlternateAttack = false;

  // Animation speeds (seconds per frame)
  static const Map<AnimAction, double> _animSpeeds = {
    AnimAction.idle: 0.20,
    AnimAction.idle2: 0.18,
    AnimAction.walk: 0.13,
    AnimAction.run: 0.09,
    AnimAction.jump: 0.10,
    AnimAction.attackClaw: 0.07,
    AnimAction.attackTail: 0.08,
    AnimAction.fireball: 0.10,
    AnimAction.evolving: 0.15,
    AnimAction.hatching: 0.30,
  };

  // Idle breathing & tilt
  double _idleBreathTimer = 0;
  double _moveTiltAngle = 0;
  double _idleSwapTimer = 0;
  bool _useIdle2 = false;

  // Hatching & evolution states
  bool isHatching = false;
  bool isEvolving = false;
  VoidCallback? onHatchComplete;
  VoidCallback? onEvolveComplete;

  DragonStage _currentStage = DragonStage.hatchling;
  DragonStage get currentStage => _currentStage;

  PlayerDragon() : super(
    size: Vector2.all(getSizeForStage(DragonStage.hatchling)),
    anchor: Anchor.center,
  );

  double get dragonSize => getSizeForStage(_currentStage);

  @override
  Future<void> onLoad() async {
    // Load all sprite sheets for the hatchling
    // Most sheets: 1824x2308 = 6 cols x 4 rows, frame 304x577
    // evoluing.png: 2128x1984 = 7 cols x 4 rows, frame 304x496
    final sheetConfig = <AnimAction, (String, int, int)>{
      AnimAction.idle:       ('dragon_hatchling/idle.png', 6, 4),
      AnimAction.idle2:      ('dragon_hatchling/idle2.png', 6, 4),
      AnimAction.walk:       ('dragon_hatchling/Walking.png', 6, 4),
      AnimAction.run:        ('dragon_hatchling/running.png', 6, 4),
      AnimAction.jump:       ('dragon_hatchling/jump.png', 6, 4),
      AnimAction.attackClaw: ('dragon_hatchling/attack_claw.png', 6, 4),
      AnimAction.attackTail: ('dragon_hatchling/attack_tail.png', 6, 4),
      AnimAction.fireball:   ('dragon_hatchling/fireball.png', 6, 4),
      AnimAction.evolving:   ('dragon_hatchling/evoluing.png', 7, 4),
      AnimAction.hatching:   ('dragon_hatchling/chocando.png', 6, 4),
    };

    for (final entry in sheetConfig.entries) {
      final action = entry.key;
      final (path, cols, rows) = entry.value;
      try {
        final image = await gameRef.images.load(path);
        _sheets[action] = SpriteSheet(
          image: image,
          srcSize: Vector2(image.width / cols, image.height / rows),
        );
        _sheetCols[action] = cols;
        _sheetRows[action] = rows;
      } catch (e) {
        debugPrint('Failed to load sprite sheet $path: $e');
      }
    }

    // Create sprite component with initial sprite
    final initialSprite = _getSpriteForFrame(AnimAction.idle, 0, 0);
    spriteComp = SpriteComponent(
      sprite: initialSprite,
      size: size,
    );
    add(spriteComp!);
    _updateHitbox();
  }

  Sprite? _getSpriteForFrame(AnimAction action, int row, int col) {
    final sheet = _sheets[action];
    if (sheet == null) return null;
    final maxCols = _sheetCols[action] ?? 6;
    final maxRows = _sheetRows[action] ?? 4;
    final r = row.clamp(0, maxRows - 1);
    final c = col.clamp(0, maxCols - 1);
    return sheet.getSprite(r, c);
  }

  void _updateHitbox() {
    children.whereType<CircleHitbox>().forEach((h) => h.removeFromParent());
    size = Vector2.all(dragonSize);
    if (spriteComp != null) {
      spriteComp!.size = size;
    }

    add(CircleHitbox(radius: dragonSize / 2));
  }

  /// Get direction from facing vector
  AnimDirection _getDirectionFromFacing() {
    final absX = facingDirection.x.abs();
    final absY = facingDirection.y.abs();

    if (absY >= absX) {
      return facingDirection.y >= 0 ? AnimDirection.down : AnimDirection.up;
    } else {
      return facingDirection.x >= 0 ? AnimDirection.right : AnimDirection.left;
    }
  }

  int _directionToRow(AnimDirection dir) {
    switch (dir) {
      case AnimDirection.down: return 0;
      case AnimDirection.left: return 1;
      case AnimDirection.right: return 2;
      case AnimDirection.up: return 3;
    }
  }

  /// Set new animation action (resets timer if changed)
  void _setAction(AnimAction newAction) {
    if (_currentAction != newAction) {
      _currentAction = newAction;
      _animTimer = 0;
      _animFrame = 0;
    }
  }

  /// Advance the sprite frame and update the sprite component
  void _tickAnimation(double dt) {
    if (spriteComp == null) return;

    final dir = _getDirectionFromFacing();
    _currentDir = dir;

    final fps = _animSpeeds[_currentAction] ?? 0.15;
    final maxCols = _sheetCols[_currentAction] ?? 6;

    _animTimer += dt;
    if (_animTimer >= fps) {
      _animTimer -= fps;

      // One-shot animations: stop at last frame
      if (_currentAction == AnimAction.attackClaw ||
          _currentAction == AnimAction.attackTail ||
          _currentAction == AnimAction.fireball ||
          _currentAction == AnimAction.jump ||
          _currentAction == AnimAction.hatching ||
          _currentAction == AnimAction.evolving) {
        if (_animFrame < maxCols - 1) {
          _animFrame++;
          if (_animFrame == maxCols - 1) {
            _onOneShotComplete(_currentAction);
          }
        }
      } else {
        // Looping animations
        _animFrame = (_animFrame + 1) % maxCols;
      }
    }

    final row = _directionToRow(_currentDir);
    final sprite = _getSpriteForFrame(_currentAction, row, _animFrame);
    if (sprite != null) {
      spriteComp!.sprite = sprite;
    }
  }

  void _setAnimState(AnimAction newState) {
    _setAction(newState);
  }

  void _onOneShotComplete(AnimAction action) {
    if (action == AnimAction.hatching) {
      isHatching = false;
      _setAction(AnimAction.idle);
      onHatchComplete?.call();
      onHatchComplete = null;
    } else if (action == AnimAction.evolving) {
      isEvolving = false;
      _setAction(AnimAction.idle);
      onEvolveComplete?.call();
      onEvolveComplete = null;
    }
  }

  void startHatching(VoidCallback? onComplete) {
    isHatching = true;
    onHatchComplete = onComplete;
    _setAction(AnimAction.hatching);
    _animFrame = 0;
    _animTimer = 0;
  }

  void startEvolution(VoidCallback? onComplete) {
    if (_currentStage == DragonStage.ancient) return;
    isEvolving = true;
    onEvolveComplete = onComplete;
    _setAction(AnimAction.evolving);
    _animFrame = 0;
    _animTimer = 0;
  }

  void advanceStage() {
    final stages = DragonStage.values;
    final idx = stages.indexOf(_currentStage);
    if (idx < stages.length - 1) {
      _currentStage = stages[idx + 1];
      _updateHitbox();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (gameRef.isGameOver || gameRef.isPaused) return;

    if (_hitFlashTimer > 0) _hitFlashTimer -= dt;

    // During hatching or evolving, only tick animation
    if (isHatching || isEvolving) {
      _tickAnimation(dt);
      return;
    }

    // ── Priority-based action selection ──
    // Fire > Attack > Jump > Run/Walk > Idle

    if (isBreathingFire) {
      _fireBreathTimer -= dt;
      if (_fireBreathTimer <= 0) {
        isBreathingFire = false;
      } else {
        _setAction(AnimAction.fireball);
      }
    }

    if (isAttacking) {
      _attackAnimTimer -= dt;
      if (_attackAnimTimer <= 0) {
        isAttacking = false;
      } else if (!isBreathingFire) {
        _setAction(_useAlternateAttack ? AnimAction.attackTail : AnimAction.attackClaw);
      }
    }

    // ── Movement ──
    if (isDashing) {
      _dashTimer -= dt;
      position += _dashDirection * dashSpeed * dt;
      if (_dashTimer <= 0) isDashing = false;
    } else {
      final dir = gameRef.joystickDirection;
      if (dir.length > 0.1) {
        facingDirection = dir.normalized();
        final speed = gameRef.effectiveSpeed;
        position += facingDirection * speed * dt;

        // Choose walk or run based on speed
        if (!isAttacking && !isBreathingFire) {
          if (speed > 180) {
            _setAction(AnimAction.run);
          } else {
            _setAction(AnimAction.walk);
          }
        }

        // Tilt in movement direction
        final targetTilt = facingDirection.y * 0.08;
        _moveTiltAngle += (targetTilt - _moveTiltAngle) * 6 * dt;

        _idleBreathTimer = 0;
        _idleSwapTimer = 0;
      } else {
        // Idle
        if (!isAttacking && !isBreathingFire) {
          // Swap between idle / idle2 every few seconds
          _idleSwapTimer += dt;
          if (_idleSwapTimer > 4.0) {
            _idleSwapTimer = 0;
            _useIdle2 = !_useIdle2;
          }
          _setAction(_useIdle2 ? AnimAction.idle2 : AnimAction.idle);
        }

        // Gentle breathing scale pulse
        _idleBreathTimer += dt;
        final breathScale = 1.0 + sin(_idleBreathTimer * 2.5) * 0.02;
        spriteComp?.scale = Vector2.all(breathScale);

        // Ease tilt back
        _moveTiltAngle *= (1 - 4 * dt).clamp(0, 1);
      }
    }

    // Drive sprite animation
    _tickAnimation(dt);

    // Apply tilt
    spriteComp?.angle = _moveTiltAngle;

    // Flip horizontally for left facing (use left row sprite, but no extra flip needed
    // as left row has its own direction in the spritesheet)
    // Reset any previous flip
    if (scale.x < 0) {
      flipHorizontallyAroundCenter();
    }

    // Clamp to world bounds
    final half = dragonSize / 2;
    position.x = position.x.clamp(half, DragonGame.worldWidth - half);
    position.y = position.y.clamp(half, DragonGame.worldHeight - half);
  }

  void performAttack(double damage) {
    if (isAttacking) return;
    isAttacking = true;
    _attackAnimTimer = attackAnimDuration;
    _useAlternateAttack = !_useAlternateAttack; // alternate claw/tail

    final attackRange = dragonSize * 1.8;
    final attackAngle = atan2(facingDirection.y, facingDirection.x);
    final enemies = gameRef.world.children.whereType<EnemyComponent>().toList();
    final playerElement = gameRef.playerElement;

    for (final enemy in enemies) {
      final toEnemy = enemy.position - position;
      final dist = toEnemy.length;
      if (dist > attackRange) continue;

      final enemyAngle = atan2(toEnemy.y, toEnemy.x);
      var angleDiff = (enemyAngle - attackAngle).abs();
      if (angleDiff > pi) angleDiff = 2 * pi - angleDiff;

      if (angleDiff < pi / 4) {
        // Apply elemental multiplier
        final enemyElement = getElementForEnemy(enemy.type.id);
        final elemMult = getElementMultiplier(playerElement, enemyElement);
        enemy.takeDamage(damage * elemMult);
      }
    }
  }

  void startFireBreath() {
    isBreathingFire = true;
    _fireBreathTimer = fireBreathDuration;
    _animFrame = 0;
    _animTimer = 0;
  }

  void startDash({required double duration}) {
    if (facingDirection.length == 0) return;
    isDashing = true;
    _dashTimer = duration;
    _dashDirection = facingDirection.normalized();
  }

  void resetDash() {
    isDashing = false;
    _dashTimer = 0;
    isAttacking = false;
    _attackAnimTimer = 0;
    isBreathingFire = false;
    _fireBreathTimer = 0;
    isHatching = false;
    isEvolving = false;
    onHatchComplete = null;
    onEvolveComplete = null;
    _currentStage = DragonStage.hatchling;
    _hitFlashTimer = 0;
    _currentAction = AnimAction.idle;
    _animFrame = 0;
    _animTimer = 0;
    _idleSwapTimer = 0;
    _useIdle2 = false;
    _useAlternateAttack = false;
    _updateHitbox();
  }

  void onHit() {
    _hitFlashTimer = 0.15;
  }

  @override
  void render(Canvas canvas) {
    // Fire breath glow effect
    if (isBreathingFire) {
      final progress = (_fireBreathTimer / fireBreathDuration).clamp(0.0, 1.0);
      final dir = facingDirection.normalized();
      final cx = size.x / 2 + dir.x * size.x * 0.6;
      final cy = size.y / 2 + dir.y * size.y * 0.6;

      // Layer 1: outer glow
      canvas.drawCircle(
        Offset(cx + dir.x * size.x * 0.3, cy + dir.y * size.x * 0.3),
        size.x * 1.0 * progress,
        Paint()
          ..color = const Color(0xFFFF4400).withAlpha((51 * progress).toInt())
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
      // Layer 2: mid fire
      canvas.drawCircle(
        Offset(cx, cy),
        size.x * 0.6 * progress,
        Paint()
          ..color = const Color(0xFFFF6600).withAlpha((128 * progress).toInt())
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      // Layer 3: hot core
      canvas.drawCircle(
        Offset(cx, cy),
        size.x * 0.3 * progress,
        Paint()
          ..color = const Color(0xFFFFDD00).withAlpha((204 * progress).toInt())
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }

    // Hit flash overlay
    if (_hitFlashTimer > 0) {
      canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 2,
          Paint()..color = Colors.white.withAlpha(128));
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    if (other is EnemyComponent && !isDashing && !isHatching && !isEvolving) {
      gameRef.onPlayerHit(other.type.attack * (1 + (gameRef.wave - 1) * 0.1));
      onHit();
    }
    super.onCollisionStart(intersectionPoints, other);
  }
}
