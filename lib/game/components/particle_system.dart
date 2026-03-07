import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../dragon_game.dart';

/// Burst particle effect
class BurstParticle extends PositionComponent with HasGameRef<DragonGame> {
  final Vector2 pos;
  final Color color;
  final int count;
  final List<_Particle> _particles = [];

  BurstParticle({
    required this.pos,
    required this.color,
    this.count = 8,
  });

  @override
  void onMount() {
    super.onMount();
    position = pos;
    final rng = Random();
    for (int i = 0; i < count; i++) {
      final angle = rng.nextDouble() * 2 * pi;
      final speed = 40 + rng.nextDouble() * 80;
      _particles.add(_Particle(
        vx: cos(angle) * speed,
        vy: sin(angle) * speed,
        life: 0.3 + rng.nextDouble() * 0.4,
        size: 2 + rng.nextDouble() * 3,
        color: color,
      ));
    }
  }

  @override
  void update(double dt) {
    for (final p in _particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt;
      p.size *= 0.97;
    }
    _particles.removeWhere((p) => p.life <= 0);
    if (_particles.isEmpty) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    for (final p in _particles) {
      final opacity = (p.life / 0.7).clamp(0, 1).toDouble();
      canvas.drawCircle(
        Offset(p.x, p.y),
        p.size,
        Paint()..color = p.color.withOpacity(opacity),
      );
    }
  }
}

class _Particle {
  double x = 0;
  double y = 0;
  double vx;
  double vy;
  double life;
  double size;
  Color color;

  _Particle({
    required this.vx,
    required this.vy,
    required this.life,
    required this.size,
    required this.color,
  });
}

/// Fire trail particle that fireballs leave behind
class FireTrailParticle extends PositionComponent with HasGameRef<DragonGame> {
  final Vector2 pos;
  double _life = 0.35;
  final double _maxLife = 0.35;
  late double _size;
  late Color _color;

  FireTrailParticle({required this.pos});

  @override
  void onMount() {
    super.onMount();
    position = pos;
    final rng = Random();
    _size = 3 + rng.nextDouble() * 5;
    // Random warm color: orange to yellow
    final r = 220 + rng.nextInt(35);
    final g = 80 + rng.nextInt(120);
    final b = rng.nextInt(30);
    _color = Color.fromARGB(255, r, g, b);
  }

  @override
  void update(double dt) {
    _life -= dt;
    _size *= 0.93;
    if (_life <= 0) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final opacity = (_life / _maxLife).clamp(0.0, 1.0);
    canvas.drawCircle(
      Offset.zero,
      _size,
      Paint()
        ..color = _color.withOpacity(opacity * 0.7)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawCircle(
      Offset.zero,
      _size * 0.5,
      Paint()..color = const Color(0xFFFFEE88).withOpacity(opacity * 0.5),
    );
  }
}
