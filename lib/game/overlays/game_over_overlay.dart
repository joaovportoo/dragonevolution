import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/game_data.dart';
import '../../data/game_state.dart';
import '../dragon_game.dart';

class GameOverOverlay extends StatelessWidget {
  final DragonGame game;
  const GameOverOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    final score = game.sessionKills * 10 + game.attributes.level * 50 + (game.wave * 25);
    final bestCombo = game.attributes.comboCount;
    final relicsFound = game.sessionRelics.length;
    return Container(
      color: const Color(0xDD000000),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'DERROTADO',
                style: GoogleFonts.cinzel(
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF8B3030),
                  letterSpacing: 6,
                  shadows: [
                    Shadow(color: Colors.black.withAlpha(200), blurRadius: 10),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Container(width: 120, height: 1, color: const Color(0xFF3A352E)),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(24),
                margin: const EdgeInsets.symmetric(horizontal: 40),
                decoration: BoxDecoration(
                  color: const Color(0xFF111111),
                  border: Border.all(color: const Color(0xFF3A352E)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Text(
                      'PONTUACAO',
                      style: GoogleFonts.cinzel(
                        fontSize: 10,
                        color: const Color(0xFF6A6058),
                        letterSpacing: 4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$score',
                      style: GoogleFonts.robotoMono(
                        fontSize: 38,
                        color: const Color(0xFFB89B5E),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(height: 1, color: const Color(0xFF2A2620)),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _statCol(Icons.whatshot, 'Abates', '${game.sessionKills}'),
                        _statCol(Icons.trending_up, 'Nivel', '${game.attributes.level}'),
                        _statCol(Icons.diamond_outlined, 'Gemas', '+${game.sessionCoins}'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(height: 1, color: const Color(0xFF2A2620)),
                    const SizedBox(height: 12),
                    // New RPG stats row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _statCol(Icons.waves, 'Onda', '${game.wave}'),
                        _statCol(Icons.bolt, 'Combo', '$bestCombo'),
                        _statCol(Icons.auto_awesome, 'Relíquias', '$relicsFound'),
                      ],
                    ),
                    // Show relics collected
                    if (relicsFound > 0) ...[
                      const SizedBox(height: 12),
                      Container(height: 1, color: const Color(0xFF2A2620)),
                      const SizedBox(height: 8),
                      Text(
                        'RELÍQUIAS ENCONTRADAS',
                        style: GoogleFonts.cinzel(
                          fontSize: 8,
                          color: const Color(0xFF6A6058),
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        alignment: WrapAlignment.center,
                        children: game.sessionRelics.map((relicId) {
                          final relic = allRelics.where((r) => r.id == relicId).firstOrNull;
                          if (relic == null) return const SizedBox.shrink();
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Color(getRelicColor(relic.rarity)).withAlpha(30),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Color(getRelicColor(relic.rarity)).withAlpha(100),
                              ),
                            ),
                            child: Text(
                              '${relic.icon} ${relic.name}',
                              style: GoogleFonts.cinzel(
                                fontSize: 9,
                                color: Color(getRelicColor(relic.rarity)),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    // Prestige hint
                    if (GameState.instance.canPrestige() && GameState.instance.prestige.rebirthCount == 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0x20F59E0B),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0x60F59E0B)),
                        ),
                        child: Text(
                          '✨ Renascimento disponível! Resete para bônus permanentes.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cinzel(
                            fontSize: 9,
                            color: const Color(0xFFF59E0B),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _rpgButton('RENASCER', () => game.restartGame()),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF141414),
                    border: Border.all(color: const Color(0xFF3A3A3A)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'MENU',
                    style: GoogleFonts.cinzel(
                      fontSize: 11,
                      color: const Color(0xFF7A7570),
                      letterSpacing: 3,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCol(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF6A6058)),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.robotoMono(
            fontSize: 16,
            color: const Color(0xFFB89B5E),
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.cinzel(
            fontSize: 9,
            color: const Color(0xFF5A5550),
          ),
        ),
      ],
    );
  }

  Widget _rpgButton(String text, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
        width: 240,
        decoration: BoxDecoration(
          color: const Color(0xFF1A1610),
          border: Border.all(color: const Color(0xFF5A4F3A), width: 1.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            text,
            style: GoogleFonts.cinzel(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: const Color(0xFFD4CCC0),
              letterSpacing: 4,
            ),
          ),
        ),
      ),
    );
  }
}
