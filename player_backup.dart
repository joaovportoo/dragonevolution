import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../dragon_game.dart';
import 'enemy.dart';

/// Dragon evolution stages based on level
enum DragonStage {
  hatchling, // level 1-2: tiny baby dragon
  young,     // level 3-4: small dragon with visible wings
  adult,     // level 5-7: full dragon
  elder,     // level 8-9: large imposing dragon
  ancient,   // level 10+: massive legendary dragon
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
    case DragonStage.hatchling: return 24;
    case DragonStage.young: return 32;
    case DragonStage.adult: return 40;
    case DragonStage.elder: return 50;
    case DragonStage.ancient: return 60;
  }
}

class PlayerDragon extends PositionComponent
    with HasGameRef<DragonGame>, CollisionCallbacks {
  Vector2 facingDirection = Vector2(0, -1);
  double _hitFlashTimer = 0;
  double _animTime = 0;

  // Attack visual state
  bool isAttacking = false;
  double _attackAnimTimer = 0;
  static const double attackAnimDuration = 0.25;

  // Dash state
  bool isDashing = false;
  double _dashTimer = 0;
  Vector2 _dashDirection = Vector2.zero();
  static const double dashSpeed = 500;

  // Fire breath visual
  bool isBreathingFire = false;
  double _fireBreathTimer = 0;
  static const double fireBreathDuration = 0.5;

  // Evolution tracking
  DragonStage _currentStage = DragonStage.hatchling;
  double _evolutionGlowTimer = 0;

  PlayerDragon() : super(
    size: Vector2.all(getSizeForStage(DragonStage.hatchling)),
    anchor: Anchor.center,
  );

  double get dragonSize => getSizeForStage(_currentStage);

  @override
  Future<void> onLoad() async {
    _updateHitbox();
  }

  void _updateHitbox() {
    children.whereType<CircleHitbox>().forEach((h) => h.removeFromParent());
    size = Vector2.all(dragonSize);
    add(CircleHitbox(radius: dragonSize / 2));
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (gameRef.isGameOver || gameRef.isPaused) return;

    _animTime += dt;
    if (_hitFlashTimer > 0) _hitFlashTimer -= dt;
    if (_evolutionGlowTimer > 0) _evolutionGlowTimer -= dt;

    // Check evolution
    final newStage = getStageForLevel(gameRef.attributes.level);
    if (newStage != _currentStage) {
      _currentStage = newStage;
      _evolutionGlowTimer = 1.5;
      _updateHitbox();
    }

    // Attack animation
    if (isAttacking) {
      _attackAnimTimer -= dt;
      if (_attackAnimTimer <= 0) {
        isAttacking = false;
      }
    }

    // Fire breath animation
    if (isBreathingFire) {
      _fireBreathTimer -= dt;
      if (_fireBreathTimer <= 0) {
        isBreathingFire = false;
      }
    }

    // Dash
    if (isDashing) {
      _dashTimer -= dt;
      position += _dashDirection * dashSpeed * dt;
      if (_dashTimer <= 0) isDashing = false;
    } else {
      final dir = gameRef.joystickDirection;
      if (dir.length > 0.1) {
        facingDirection = dir.normalized();
        final speed = gameRef.attributes.speed;
        position += facingDirection * speed * dt;
      }
    }

    final half = dragonSize / 2;
    position.x = position.x.clamp(half, DragonGame.worldWidth - half);
    position.y = position.y.clamp(half, DragonGame.worldHeight - half);
  }

  /// Called by DragonGame when attack button is pressed
  void performAttack(double damage) {
    if (isAttacking) return;
    isAttacking = true;
    _attackAnimTimer = attackAnimDuration;

    // Deal damage to enemies in a cone in front of the dragon
    final attackRange = dragonSize * 1.8;
    final attackAngle = atan2(facingDirection.y, facingDirection.x);
    final enemies = gameRef.world.children.whereType<EnemyComponent>().toList();

    for (final enemy in enemies) {
      final toEnemy = enemy.position - position;
      final dist = toEnemy.length;
      if (dist > attackRange) continue;

      final enemyAngle = atan2(toEnemy.y, toEnemy.x);
      var angleDiff = (enemyAngle - attackAngle).abs();
      if (angleDiff > pi) angleDiff = 2 * pi - angleDiff;

      // 90 degree cone (45 each side)
      if (angleDiff < pi / 4) {
        enemy.takeDamage(damage);
      }
    }
  }

  /// Start fire breath (visual only — damage is handled by projectiles)
  void startFireBreath() {
    isBreathingFire = true;
    _fireBreathTimer = fireBreathDuration;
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
    _currentStage = DragonStage.hatchling;
    _updateHitbox();
  }

  void onHit() {
    _hitFlashTimer = 0.15;
  }

  @override
  void render(Canvas canvas) {
    final skin = gameRef.currentSkin;
    final angle = atan2(facingDirection.y, facingDirection.x);
    final isFlash = _hitFlashTimer > 0;
    final wingFlap = sin(_animTime * 6) * 0.15;
    final half = dragonSize / 2;
    final scale = dragonSize / 36.0; // base reference scale

    canvas.save();
    canvas.translate(half, half);
    canvas.rotate(angle + pi / 2);

    // Evolution glow
    if (_evolutionGlowTimer > 0) {
      final glowOpacity = (_evolutionGlowTimer / 1.5).clamp(0.0, 1.0);
      final glowPaint = Paint()
        ..color = const Color(0xFFB89B5E).withOpacity(glowOpacity * 0.5)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 20 * scale);
      canvas.drawCircle(Offset.zero, half + 15 * scale, glowPaint);
    }

    // Dash trail glow
    if (isDashing) {
      final glowPaint = Paint()
        ..color = skin.glow
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 18 * scale);
      canvas.drawCircle(Offset.zero, half + 10 * scale, glowPaint);
    }

    // Shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, 2 * scale), width: 28 * scale, height: 10 * scale),
      Paint()..color = Colors.black.withOpacity(0.25),
    );

    // ── TAIL ──
    final tailPaint = Paint()
      ..color = isFlash ? Colors.white70 : skin.tertiary
      ..strokeWidth = 4 * scale
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final tailSway = sin(_animTime * 4) * 3 * scale;
    final tailLen = _getTailLength();
    final tailPath = Path()
      ..moveTo(0, half * 0.5)
      ..cubicTo(-4 * scale + tailSway, half * 0.5 + 6 * scale,
                4 * scale + tailSway, half * 0.5 + 12 * scale,
                -2 * scale + tailSway, half * 0.5 + tailLen * 0.6)
      ..cubicTo(-6 * scale + tailSway, half * 0.5 + tailLen * 0.75,
                2 * scale, half * 0.5 + tailLen * 0.85,
                0, half * 0.5 + tailLen);
    canvas.drawPath(tailPath, tailPaint);

    // Tail tip
    if (_currentStage.index >= DragonStage.young.index) {
      final tipPaint = Paint()..color = isFlash ? Colors.white70 : skin.secondary;
      final tipY = half * 0.5 + tailLen;
      final tipSize = 4 * scale;
      final tipPath = Path()
        ..moveTo(0, tipY)
        ..lineTo(-tipSize, tipY - tipSize)
        ..lineTo(0, tipY + tipSize * 0.5)
        ..lineTo(tipSize, tipY - tipSize)
        ..close();
      canvas.drawPath(tipPath, tipPaint);
    }

    // ── WINGS ──
    final wingAngle = wingFlap;
    final wingScale = _getWingScale();
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(side, 1);
      canvas.rotate(wingAngle * side);

      // Wing membrane
      final membranePaint = Paint()
        ..color = (isFlash ? Colors.white54 : skin.primary).withOpacity(0.3);
      final memPath = Path()
        ..moveTo(8 * scale, -4 * scale)
        ..lineTo(22 * scale * wingScale, -14 * scale * wingScale)
        ..lineTo(26 * scale * wingScale, -6 * scale * wingScale)
        ..lineTo(20 * scale * wingScale, 0)
        ..lineTo(18 * scale * wingScale, 6 * scale)
        ..lineTo(8 * scale, 4 * scale)
        ..close();
      canvas.drawPath(memPath, membranePaint);

      // Extra wing segments for elder+
      if (_currentStage.index >= DragonStage.elder.index) {
        final extraMem = Path()
          ..moveTo(22 * scale * wingScale, -14 * scale * wingScale)
          ..lineTo(30 * scale * wingScale, -20 * scale * wingScale)
          ..lineTo(32 * scale * wingScale, -10 * scale * wingScale)
          ..lineTo(26 * scale * wingScale, -6 * scale * wingScale)
          ..close();
        canvas.drawPath(extraMem, membranePaint);
      }

      // Wing bones
      final bonePaint = Paint()
        ..color = isFlash ? Colors.white70 : skin.secondary
        ..strokeWidth = 1.5 * scale
        ..style = PaintingStyle.stroke;
      canvas.drawLine(Offset(8 * scale, -2 * scale),
          Offset(22 * scale * wingScale, -14 * scale * wingScale), bonePaint);
      canvas.drawLine(Offset(8 * scale, 0),
          Offset(26 * scale * wingScale, -6 * scale * wingScale), bonePaint);
      canvas.drawLine(Offset(8 * scale, 2 * scale),
          Offset(20 * scale * wingScale, 0), bonePaint);

      canvas.restore();
    }

    // ── BODY ──
    final bodyColor = isFlash ? Colors.white : skin.primary;
    final bodyW = 22 * scale;
    final bodyH = 28 * scale;
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: bodyW, height: bodyH),
      Paint()..color = bodyColor,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: bodyW, height: bodyH),
      Paint()
        ..color = isFlash ? Colors.white70 : skin.secondary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * scale,
    );

    // Scale pattern
    if (!isFlash) {
      final scalePaint = Paint()
        ..color = skin.secondary.withOpacity(0.4)
        ..strokeWidth = 0.8 * scale
        ..style = PaintingStyle.stroke;
      for (double y = -6 * scale; y <= 8 * scale; y += 4 * scale) {
        final w = 7.0 * scale * (1 - (y.abs() / (14 * scale)).clamp(0, 1));
        canvas.drawLine(Offset(-w, y), Offset(0, y + 2.5 * scale), scalePaint);
        canvas.drawLine(Offset(w, y), Offset(0, y + 2.5 * scale), scalePaint);
      }
    }

    // Belly
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, 3 * scale), width: 10 * scale, height: 14 * scale),
      Paint()..color = (isFlash ? Colors.white : skin.tertiary).withOpacity(0.3),
    );

    // ── SPIKES (adult+) ──
    if (_currentStage.index >= DragonStage.adult.index) {
      final spikePaint = Paint()..color = isFlash ? Colors.white70 : skin.horns;
      final spikeCount = _currentStage.index >= DragonStage.elder.index ? 5 : 3;
      for (int i = 0; i < spikeCount; i++) {
        final sy = -bodyH * 0.3 + i * (bodyH * 0.6 / (spikeCount - 1));
        final spikeH = 5 * scale * (1 - (i / spikeCount) * 0.3);
        final spike = Path()
          ..moveTo(-2 * scale, sy)
          ..lineTo(0, sy - spikeH)
          ..lineTo(2 * scale, sy)
          ..close();
        canvas.drawPath(spike, spikePaint);
      }
    }

    // ── HEAD ──
    final headSize = _getHeadSize() * scale;
    final headY = -13 * scale;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, headY), width: headSize, height: headSize * 0.75),
      Paint()..color = isFlash ? Colors.white : skin.primary,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, headY), width: headSize, height: headSize * 0.75),
      Paint()
        ..color = isFlash ? Colors.white70 : skin.secondary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * scale,
    );

    // Horns
    final hornLen = _getHornLength() * scale;
    final hornPaint = Paint()
      ..color = isFlash ? Colors.white70 : skin.horns
      ..strokeWidth = 2.5 * scale
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final lHorn = Path()
      ..moveTo(-5 * scale, headY - 4 * scale)
      ..quadraticBezierTo(-10 * scale, headY - hornLen * 0.6, -7 * scale, headY - hornLen);
    canvas.drawPath(lHorn, hornPaint);
    final rHorn = Path()
      ..moveTo(5 * scale, headY - 4 * scale)
      ..quadraticBezierTo(10 * scale, headY - hornLen * 0.6, 7 * scale, headY - hornLen);
    canvas.drawPath(rHorn, hornPaint);

    // Extra horns for ancient
    if (_currentStage == DragonStage.ancient) {
      final smallHorn = Paint()
        ..color = isFlash ? Colors.white70 : skin.horns
        ..strokeWidth = 1.8 * scale
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawPath(Path()
        ..moveTo(-3 * scale, headY - 6 * scale)
        ..quadraticBezierTo(-14 * scale, headY - 10 * scale, -12 * scale, headY - hornLen * 0.8),
        smallHorn);
      canvas.drawPath(Path()
        ..moveTo(3 * scale, headY - 6 * scale)
        ..quadraticBezierTo(14 * scale, headY - 10 * scale, 12 * scale, headY - hornLen * 0.8),
        smallHorn);
    }

    // Eyes
    final eyeSize = _getEyeSize() * scale;
    final eyeOuter = Paint()..color = isFlash ? Colors.white : skin.eye;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-4 * scale, headY), width: eyeSize, height: eyeSize * 1.1),
      eyeOuter,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(4 * scale, headY), width: eyeSize, height: eyeSize * 1.1),
      eyeOuter,
    );
    if (!isFlash) {
      final pupilPaint = Paint()
        ..color = const Color(0xFF0A0A0A)
        ..strokeWidth = 1.2 * scale
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final pupilH = eyeSize * 0.6;
      canvas.drawLine(Offset(-4 * scale, headY - pupilH), Offset(-4 * scale, headY + pupilH), pupilPaint);
      canvas.drawLine(Offset(4 * scale, headY - pupilH), Offset(4 * scale, headY + pupilH), pupilPaint);
    }

    // Nostrils
    if (!isFlash) {
      final nostrilPaint = Paint()..color = skin.secondary;
      canvas.drawCircle(Offset(-2.5 * scale, headY + 3.5 * scale), 0.8 * scale, nostrilPaint);
      canvas.drawCircle(Offset(2.5 * scale, headY + 3.5 * scale), 0.8 * scale, nostrilPaint);
    }

    // ── ATTACK ANIMATION (bite/claw) ──
    if (isAttacking) {
      final attackProgress = 1.0 - (_attackAnimTimer / attackAnimDuration);
      final swipeAngle = sin(attackProgress * pi) * 0.8;
      final clawLen = 16 * scale;
      final clawColor = isFlash ? Colors.white : const Color(0xFFE0D0A0);

      for (final side in [-1.0, 1.0]) {
        canvas.save();
        canvas.rotate(swipeAngle * side);
        final clawPaint = Paint()
          ..color = clawColor.withOpacity(0.8)
          ..strokeWidth = 2.5 * scale
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;

        // Three claw marks
        for (int c = -1; c <= 1; c++) {
          final cx = side * 6 * scale + c * 3 * scale;
          canvas.drawLine(
            Offset(cx, headY - 4 * scale),
            Offset(cx + side * 4 * scale, headY - 4 * scale - clawLen),
            clawPaint,
          );
        }
        canvas.restore();
      }

      // Impact arc
      final arcProgress = sin(attackProgress * pi);
      final arcPaint = Paint()
        ..color = const Color(0xFFB89B5E).withOpacity(arcProgress * 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * scale;
      canvas.drawArc(
        Rect.fromCenter(center: Offset(0, headY - 8 * scale),
            width: dragonSize * 1.2, height: dragonSize * 1.2),
        -pi * 0.7, pi * 0.4 * arcProgress, false, arcPaint,
      );
    }

    // ── FIRE BREATH ──
    if (isBreathingFire) {
      final breathProgress = 1.0 - (_fireBreathTimer / fireBreathDuration);
      _drawFireBreath(canvas, scale, headY, breathProgress);
    }

    canvas.restore();
  }

  void _drawFireBreath(Canvas canvas, double scale, double headY, double progress) {
    final breathLen = 60 * scale * (0.3 + progress * 0.7);
    final spreadAngle = 0.4 + progress * 0.3;
    final flicker = sin(_animTime * 20) * 2 * scale;
    final opacity = (1.0 - progress * 0.5).clamp(0.0, 1.0);

    // Fire core (bright yellow-orange)
    for (int i = 0; i < 5; i++) {
      final ang = -spreadAngle + (i / 4) * spreadAngle * 2;
      final endX = sin(ang) * breathLen + flicker * (i % 2 == 0 ? 1 : -1);
      final endY = headY - 8 * scale - cos(ang) * breathLen;

      final firePath = Path()
        ..moveTo(0, headY - 4 * scale)
        ..quadraticBezierTo(
          endX * 0.5, headY - 4 * scale + (endY - headY + 4 * scale) * 0.5,
          endX, endY,
        );

      // Outer glow (red-orange)
      canvas.drawPath(firePath, Paint()
        ..color = const Color(0xFFFF4500).withOpacity(opacity * 0.3)
        ..strokeWidth = 8 * scale
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * scale));

      // Mid flame (orange)
      canvas.drawPath(firePath, Paint()
        ..color = const Color(0xFFFF8C00).withOpacity(opacity * 0.6)
        ..strokeWidth = 4 * scale
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke);

      // Core (yellow-white)
      canvas.drawPath(firePath, Paint()
        ..color = const Color(0xFFFFD700).withOpacity(opacity * 0.8)
        ..strokeWidth = 2 * scale
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke);
    }

    // Glow at mouth
    canvas.drawCircle(
      Offset(0, headY - 4 * scale),
      6 * scale,
      Paint()
        ..color = const Color(0xFFFF6600).withOpacity(opacity * 0.4)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8 * scale),
    );
  }

  double _getTailLength() {
    switch (_currentStage) {
      case DragonStage.hatchling: return 14;
      case DragonStage.young: return 20;
      case DragonStage.adult: return 28;
      case DragonStage.elder: return 36;
      case DragonStage.ancient: return 44;
    }
  }

  double _getWingScale() {
    switch (_currentStage) {
      case DragonStage.hatchling: return 0.5;
      case DragonStage.young: return 0.8;
      case DragonStage.adult: return 1.0;
      case DragonStage.elder: return 1.3;
      case DragonStage.ancient: return 1.6;
    }
  }

  double _getHeadSize() {
    switch (_currentStage) {
      case DragonStage.hatchling: return 14;
      case DragonStage.young: return 16;
      case DragonStage.adult: return 18;
      case DragonStage.elder: return 21;
      case DragonStage.ancient: return 24;
    }
  }

  double _getHornLength() {
    switch (_currentStage) {
      case DragonStage.hatchling: return 6;
      case DragonStage.young: return 10;
      case DragonStage.adult: return 14;
      case DragonStage.elder: return 18;
      case DragonStage.ancient: return 22;
    }
  }

  double _getEyeSize() {
    switch (_currentStage) {
      case DragonStage.hatchling: return 5; // big cute eyes
      case DragonStage.young: return 4.5;
      case DragonStage.adult: return 4.5;
      case DragonStage.elder: return 5;
      case DragonStage.ancient: return 5.5;
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    if (other is EnemyComponent && !isDashing) {
      gameRef.onPlayerHit(other.type.attack * (1 + (gameRef.wave - 1) * 0.1));
      onHit();
    }
    super.onCollisionStart(intersectionPoints, other);
  }
}
