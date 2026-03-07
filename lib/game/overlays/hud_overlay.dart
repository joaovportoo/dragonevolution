import 'dart:math';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/game_data.dart';
import '../../data/game_state.dart';
import '../dragon_game.dart';

class HudOverlay extends StatefulWidget {
  final DragonGame game;
  const HudOverlay({super.key, required this.game});

  @override
  State<HudOverlay> createState() => _HudOverlayState();
}

class _HudOverlayState extends State<HudOverlay> {
  // Joystick
  Offset _joystickCenter = Offset.zero;
  Offset _joystickKnob = Offset.zero;
  bool _joystickActive = false;
  int? _joystickPointer;
  static const double _joystickRadius = 60;
  static const double _knobRadius = 22;

  @override
  void initState() {
    super.initState();
    _startUpdateLoop();
  }

  void _startUpdateLoop() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(milliseconds: 80));
      if (mounted) {
        setState(() {});
        return true;
      }
      return false;
    });
  }

  // ── Pointer-based Joystick ──
  void _onPointerDown(PointerDownEvent event) {
    if (_joystickPointer != null) return;
    _joystickPointer = event.pointer;
    widget.game.joystickActiveFromTouch = true;
    setState(() {
      _joystickActive = true;
      _joystickCenter = event.localPosition;
      _joystickKnob = event.localPosition;
    });
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _joystickPointer) return;
    final delta = event.localPosition - _joystickCenter;
    final dist = delta.distance;
    final clamped = dist > _joystickRadius
        ? _joystickCenter + (delta / dist) * _joystickRadius
        : event.localPosition;
    setState(() {
      _joystickKnob = clamped;
    });
    if (dist > 8) {
      final normalized = delta / max(dist, _joystickRadius);
      widget.game.joystickDirection = Vector2(normalized.dx, normalized.dy);
    } else {
      widget.game.joystickDirection = Vector2.zero();
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _joystickPointer) return;
    _joystickPointer = null;
    widget.game.joystickActiveFromTouch = false;
    setState(() { _joystickActive = false; });
    widget.game.joystickDirection = Vector2.zero();
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (event.pointer != _joystickPointer) return;
    _joystickPointer = null;
    widget.game.joystickActiveFromTouch = false;
    setState(() { _joystickActive = false; });
    widget.game.joystickDirection = Vector2.zero();
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final attrs = game.attributes;
    final screenSize = MediaQuery.of(context).size;
    final topPad = MediaQuery.of(context).padding.top;

    return Stack(
      children: [
        // ── Top HUD Panel ──
        Positioned(
          top: topPad + 6,
          left: 10,
          right: 10,
          child: _buildTopPanel(game, attrs),
        ),

        // ── Combo / Crit / Relic messages ──
        if (game.critMessageTimer > 0 && game.lastCritMessage != null)
          Positioned(
            top: topPad + 115,
            left: 0,
            right: 0,
            child: Center(
              child: _buildFloatingMessage(
                game.lastCritMessage!,
                const Color(0xFFFFD700),
                game.critMessageTimer / 1.5,
              ),
            ),
          ),
        if (game.comboMessageTimer > 0 && game.lastComboMessage != null)
          Positioned(
            top: topPad + 140,
            left: 0,
            right: 0,
            child: Center(
              child: _buildFloatingMessage(
                game.lastComboMessage!,
                const Color(0xFFFF6B35),
                game.comboMessageTimer / 2.0,
              ),
            ),
          ),
        if (game.relicMessageTimer > 0 && game.lastRelicMessage != null)
          Positioned(
            top: topPad + 165,
            left: 0,
            right: 0,
            child: Center(
              child: _buildFloatingMessage(
                game.lastRelicMessage!,
                const Color(0xFFA855F7),
                game.relicMessageTimer / 3.0,
              ),
            ),
          ),

        // ── Boss Wave Banner ──
        if (game.isBossWave && game.wave % 5 == 0)
          Positioned(
            top: topPad + 90,
            left: 40,
            right: 40,
            child: _buildBossWaveBanner(game.wave),
          ),

        // ── Joystick area ──
        Positioned(
          left: 0,
          bottom: 0,
          width: screenSize.width * 0.5,
          height: screenSize.height * 0.45,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _onPointerDown,
            onPointerMove: _onPointerMove,
            onPointerUp: _onPointerUp,
            onPointerCancel: _onPointerCancel,
            child: CustomPaint(
              painter: _joystickActive
                  ? _JoystickPainter(
                      center: _joystickCenter,
                      knob: _joystickKnob,
                      radius: _joystickRadius,
                      knobRadius: _knobRadius,
                    )
                  : null,
            ),
          ),
        ),

        // ── Attack button ──
        Positioned(
          right: 24,
          bottom: 150,
          child: _buildAttackButton(game),
        ),

        // ── Ability button (Fire) ──
        Positioned(
          right: 24,
          bottom: 80,
          child: _buildAbilityButton(game),
        ),

        // ── Pause button ──
        Positioned(
          top: topPad + 8,
          right: 10,
          child: _buildPauseButton(game),
        ),

        // ── Bottom stats ──
        Positioned(
          bottom: 10,
          left: 0,
          right: 0,
          child: Center(child: _buildBottomBar(game)),
        ),

        // ── Keyboard hint (web) ──
        Positioned(
          bottom: 36,
          left: 0,
          right: 0,
          child: Center(
            child: Text(
              'WASD: Move | F / Space: Attack | Q: Fire | Esc: Pause',
              style: GoogleFonts.robotoMono(
                fontSize: 8,
                color: const Color(0xFF3A3A3A),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════
  //  TOP PANEL: Level + HP + XP + Attributes
  // ═══════════════════════════════════════════
  Widget _buildTopPanel(DragonGame game, attrs) {
    final hpPct = (attrs.hp / attrs.maxHp).clamp(0.0, 1.0);
    final xpPct = attrs.xpToNext > 0
        ? (attrs.xp / attrs.xpToNext).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xF0101010),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF2A2620), width: 0.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1: Level + HP bar
          Row(
            children: [
              // Level badge
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1610),
                  border: Border.all(color: const Color(0xFF5A4F3A), width: 1.5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${attrs.level}',
                      style: GoogleFonts.cinzel(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFFB89B5E),
                        height: 1,
                      ),
                    ),
                    Text(
                      'LVL',
                      style: GoogleFonts.cinzel(
                        fontSize: 7,
                        color: const Color(0xFF6A6058),
                        letterSpacing: 2,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // HP + XP bars
              Expanded(
                child: Column(
                  children: [
                    _buildStatBar(
                      label: 'HP',
                      value: '${attrs.hp.toInt()} / ${attrs.maxHp.toInt()}',
                      pct: hpPct,
                      height: 14,
                      fillColors: hpPct > 0.5
                          ? [const Color(0xFF8B2020), const Color(0xFFC03030)]
                          : hpPct > 0.25
                              ? [const Color(0xFF8B5020), const Color(0xFFC07020)]
                              : [const Color(0xFFC02020), const Color(0xFFE03030)],
                      labelColor: const Color(0xFFD04040),
                      bgColor: const Color(0xFF1A0E0E),
                      borderColor: const Color(0xFF3A2020),
                    ),
                    const SizedBox(height: 4),
                    _buildStatBar(
                      label: 'EXP',
                      value: '${attrs.xp} / ${attrs.xpToNext}',
                      pct: xpPct,
                      height: 10,
                      fillColors: [const Color(0xFF6A5A20), const Color(0xFF9A8A30)],
                      labelColor: const Color(0xFFB89B5E),
                      bgColor: const Color(0xFF1A1610),
                      borderColor: const Color(0xFF3A3020),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Row 2: ATK / DEF / SPD attribute bars
          Row(
            children: [
              Expanded(
                child: _buildAttributeBar(
                  icon: Icons.local_fire_department,
                  label: 'ATK',
                  value: attrs.attack.toInt(),
                  maxValue: (50 + attrs.level * 5).toInt(),
                  barColor: const Color(0xFFA03030),
                  iconColor: const Color(0xFFC04040),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildAttributeBar(
                  icon: Icons.shield_outlined,
                  label: 'DEF',
                  value: attrs.defense.toInt(),
                  maxValue: (30 + attrs.level * 3).toInt(),
                  barColor: const Color(0xFF407040),
                  iconColor: const Color(0xFF60A060),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildAttributeBar(
                  icon: Icons.speed,
                  label: 'SPD',
                  value: attrs.speed.toInt(),
                  maxValue: 300,
                  barColor: const Color(0xFF405080),
                  iconColor: const Color(0xFF6080B0),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Stat bar (HP / XP) ──
  Widget _buildStatBar({
    required String label,
    required String value,
    required double pct,
    required double height,
    required List<Color> fillColors,
    required Color labelColor,
    required Color bgColor,
    required Color borderColor,
  }) {
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          // Background
          Container(
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(height / 2),
              border: Border.all(color: borderColor, width: 0.5),
            ),
          ),
          // Fill
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: pct.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: fillColors,
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(height / 2),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(height / 2),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withOpacity(0.12),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.5],
                  ),
                ),
              ),
            ),
          ),
          // Label + value text
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.cinzel(
                      fontSize: height > 12 ? 8 : 7,
                      fontWeight: FontWeight.w900,
                      color: labelColor,
                      letterSpacing: 1.5,
                      shadows: [
                        Shadow(
                          color: Colors.black.withOpacity(0.8),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    value,
                    style: GoogleFonts.robotoMono(
                      fontSize: height > 12 ? 8 : 7,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xCCD4CCC0),
                      shadows: [
                        Shadow(
                          color: Colors.black.withOpacity(0.8),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Attribute bar (ATK / DEF / SPD) ──
  Widget _buildAttributeBar({
    required IconData icon,
    required String label,
    required int value,
    required int maxValue,
    required Color barColor,
    required Color iconColor,
  }) {
    final pct = (value / maxValue).clamp(0.0, 1.0);
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: barColor.withOpacity(0.3), width: 0.5),
      ),
      child: Row(
        children: [
          Icon(icon, size: 12, color: iconColor),
          const SizedBox(width: 3),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.cinzel(
                        fontSize: 7,
                        fontWeight: FontWeight.w900,
                        color: iconColor,
                        letterSpacing: 1.5,
                      ),
                    ),
                    Text(
                      '$value',
                      style: GoogleFonts.robotoMono(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFD4CCC0),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                SizedBox(
                  height: 5,
                  child: Stack(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A0A0A),
                          borderRadius: BorderRadius.circular(2.5),
                        ),
                      ),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: pct,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [barColor, barColor.withOpacity(0.7)],
                            ),
                            borderRadius: BorderRadius.circular(2.5),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(2.5),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withOpacity(0.15),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.5],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Attack button (melee) ──
  Widget _buildAttackButton(DragonGame game) {
    return GestureDetector(
      onTap: () => game.meleeAttack(),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF2A1818),
          border: Border.all(
            color: const Color(0xFF8A5050),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8A3030).withOpacity(0.2),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
        child: const Center(
          child: Icon(
            Icons.flash_on,
            size: 28,
            color: Color(0xFFE0D0A0),
          ),
        ),
      ),
    );
  }

  // ── Ability button (fire breath) ──
  Widget _buildAbilityButton(DragonGame game) {
    final power = GameState.instance.equippedPower;
    final hasPower = power != null && GameState.instance.getSkillLevel(power) >= 1;
    if (!hasPower) return const SizedBox.shrink();

    final onCooldown = game.abilityCooldown > 0;
    final cdPct = game.abilityCooldownMax > 0
        ? (game.abilityCooldown / game.abilityCooldownMax).clamp(0.0, 1.0)
        : 0.0;
    final skill = GameState.instance.getSkillDef(power);

    return GestureDetector(
      onTap: () => game.useAbility(),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: onCooldown
              ? const Color(0xFF1A1A1A)
              : const Color(0xFF2A2218),
          border: Border.all(
            color: onCooldown
                ? const Color(0xFF3A3A3A)
                : const Color(0xFF8A7A50),
            width: 2,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (onCooldown)
              SizedBox(
                width: 52,
                height: 52,
                child: CircularProgressIndicator(
                  value: 1 - cdPct,
                  strokeWidth: 2.5,
                  color: const Color(0xFF8A7A50),
                  backgroundColor: Colors.transparent,
                ),
              ),
            Text(
              skill?.icon ?? 'Q',
              style: TextStyle(
                fontSize: 22,
                color: onCooldown ? const Color(0xFF4A4A4A) : const Color(0xFFD4CCC0),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Pause button ──
  Widget _buildPauseButton(DragonGame game) {
    return GestureDetector(
      onTap: () => game.pauseGame(),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xF0101010),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF2A2620)),
        ),
        child: const Icon(Icons.pause, color: Color(0xFF7A7570), size: 18),
      ),
    );
  }

  // ── Bottom stats bar ──
  Widget _buildBottomBar(DragonGame game) {
    final combo = game.attributes.comboCount;
    final elemInfo = elementData[game.playerElement];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xF0101010),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2A2620).withAlpha(100)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _bottomStat(Icons.whatshot, '${game.sessionKills}', const Color(0xFF8B4040)),
          const SizedBox(width: 10),
          _bottomStat(Icons.diamond_outlined, '${game.sessionCoins}', const Color(0xFF7A6A8A)),
          const SizedBox(width: 10),
          _bottomStat(Icons.waves, 'W${game.wave}', const Color(0xFF5A7A8A)),
          if (combo > 0) ...[
            const SizedBox(width: 10),
            _bottomStat(Icons.bolt, 'x$combo', const Color(0xFFFF6B35)),
          ],
          if (game.sessionRelics.isNotEmpty) ...[
            const SizedBox(width: 10),
            _bottomStat(Icons.auto_awesome, '${game.sessionRelics.length}', const Color(0xFFA855F7)),
          ],
          if (elemInfo != null && game.playerElement != ElementType.neutral) ...[
            const SizedBox(width: 10),
            Text(
              elemInfo.icon,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _bottomStat(IconData icon, String value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          value,
          style: GoogleFonts.robotoMono(
            fontSize: 12,
            color: const Color(0xFFD4CCC0),
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // ── Floating message widget ──
  Widget _buildFloatingMessage(String text, Color color, double opacity) {
    return AnimatedOpacity(
      opacity: opacity.clamp(0.0, 1.0),
      duration: const Duration(milliseconds: 100),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: color.withAlpha(30),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withAlpha(100), width: 1),
        ),
        child: Text(
          text,
          style: GoogleFonts.cinzel(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: color,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }

  // ── Boss wave banner ──
  Widget _buildBossWaveBanner(int wave) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0x00000000), Color(0xCC8B0000), Color(0x00000000)],
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        child: Text(
          '⚔️ ONDA BOSS $wave ⚔️',
          style: GoogleFonts.cinzel(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: const Color(0xFFFF4444),
            letterSpacing: 3,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════
//  JOYSTICK PAINTER
// ═══════════════════════════════════════════
class _JoystickPainter extends CustomPainter {
  final Offset center;
  final Offset knob;
  final double radius;
  final double knobRadius;

  _JoystickPainter({
    required this.center,
    required this.knob,
    required this.radius,
    required this.knobRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0x20B89B5E)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0x50706040)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(
      knob,
      knobRadius,
      Paint()
        ..color = const Color(0xAA8A7A50)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      knob,
      knobRadius,
      Paint()
        ..color = const Color(0xFFB89B5E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _JoystickPainter oldDelegate) => true;
}
