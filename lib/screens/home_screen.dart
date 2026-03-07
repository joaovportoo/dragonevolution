import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/game_data.dart';
import '../data/game_state.dart';
import 'game_screen.dart';
import 'skills_screen.dart';
import 'quests_screen.dart';
import 'skins_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _fadeController;
  late Animation<double> _pulseAnim;
  late Animation<double> _fadeAnim;
  int _currentTab = 2;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    GameState.instance.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _pulseController.dispose();
    _fadeController.dispose();
    GameState.instance.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      body: IndexedStack(
        index: _currentTab,
        children: [
          const SkillsScreen(),
          const QuestsScreen(),
          _buildHome(context),
          _buildPrestige(context),
          const SkinsScreen(),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildHome(BuildContext context) {
    final state = GameState.instance;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D0D),
        image: DecorationImage(
          image: const AssetImage('assets/images/title_screen.png'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.65), BlendMode.darken),
        ),
      ),
      child: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final h = constraints.maxHeight;
              final emblemSize = (h * 0.22).clamp(80.0, 180.0);
              final emblemIcon = (emblemSize * 0.45).clamp(36.0, 80.0);
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: h),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _statChip(Icons.diamond_outlined, '${state.coins}'),
                            _statChip(Icons.emoji_events_outlined, '${state.highScore}'),
                          ],
                        ),
                      ),
                      // Dragon emblem spacing
                      SizedBox(height: emblemSize),
                      const SizedBox(height: 16),
                      // Title
                      Text(
                        'DRAGON',
                        style: GoogleFonts.cinzel(
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFFB89B5E),
                          letterSpacing: 6,
                          shadows: [
                            Shadow(color: Colors.black.withOpacity(0.6), blurRadius: 8),
                          ],
                        ),
                      ),
                      Text(
                        'EVOLUTION',
                        style: GoogleFonts.cinzel(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF8A7A5A),
                          letterSpacing: 10,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'A  A S C E N S A O  D O  D R A G A O',
                        style: GoogleFonts.cinzel(
                          fontSize: 9,
                          color: const Color(0xFF5A5550),
                          letterSpacing: 3,
                        ),
                      ),
                      const SizedBox(height: 28),
                      ScaleTransition(
                        scale: _pulseAnim,
                        child: _buildPlayButton(context),
                      ),
                      const SizedBox(height: 16),
                      _buildStatsSummary(state),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPlayButton(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const GameScreen(),
            transitionsBuilder: (_, anim, __, child) {
              return FadeTransition(opacity: anim, child: child);
            },
            transitionDuration: const Duration(milliseconds: 400),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 52, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1610),
          border: Border.all(color: const Color(0xFF5A4F3A), width: 1.5),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8A7A50).withOpacity(0.15),
              blurRadius: 20,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Text(
          'JOGAR',
          style: GoogleFonts.cinzel(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: const Color(0xFFD4CCC0),
            letterSpacing: 6,
          ),
        ),
      ),
    );
  }

  Widget _buildStatsSummary(GameState state) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        border: Border.all(color: const Color(0xFF2A2620)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _miniStat(Icons.whatshot, 'Abates', '${state.totalKills}'),
          Container(width: 1, height: 30, color: const Color(0xFF2A2620)),
          _miniStat(Icons.emoji_events_outlined, 'Recorde', '${state.highScore}'),
          Container(width: 1, height: 30, color: const Color(0xFF2A2620)),
          _miniStat(Icons.diamond_outlined, 'Gemas', '${state.coins}'),
          if (state.prestige.rebirthCount > 0) ...[          Container(width: 1, height: 30, color: const Color(0xFF2A2620)),
          _miniStat(Icons.auto_awesome, 'Renascer', '${state.prestige.rebirthCount}'),
          ],
        ],
      ),
    );
  }

  Widget _miniStat(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF6A6058)),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.robotoMono(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: const Color(0xFFB89B5E),
          ),
        ),
        Text(
          label,
          style: GoogleFonts.cinzel(
            fontSize: 9,
            color: const Color(0xFF5A5550),
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  Widget _statChip(IconData icon, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        border: Border.all(color: const Color(0xFF2A2620)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF8A7A50)),
          const SizedBox(width: 6),
          Text(
            value,
            style: GoogleFonts.robotoMono(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: const Color(0xFFD4CCC0),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrestige(BuildContext context) {
    final state = GameState.instance;
    final p = state.prestige;
    final canPrestige = state.canPrestige();
    return Container(
      color: const Color(0xFF0D0D0D),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Color(0xFFB89B5E), size: 26),
                  const SizedBox(width: 10),
                  Text(
                    'PRESTIGIO',
                    style: GoogleFonts.cinzel(
                      fontSize: 22,
                      color: const Color(0xFFB89B5E),
                      letterSpacing: 3,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Renasca para ganhar bonus permanentes.',
                style: GoogleFonts.cinzel(fontSize: 11, color: const Color(0xFF6A6058)),
              ),
              const SizedBox(height: 20),
              // Rebirth count & bonuses
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF111111),
                  border: Border.all(color: const Color(0xFF2A2620)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Text(
                      '${p.rebirthCount}',
                      style: GoogleFonts.cinzel(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFFB89B5E),
                      ),
                    ),
                    Text(
                      'RENASCIMENTOS',
                      style: GoogleFonts.cinzel(
                        fontSize: 11,
                        color: const Color(0xFF6A6058),
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _prestigeBonus('ATK', '+${(p.rebirthCount * 5)}%', Icons.flash_on),
                    _prestigeBonus('DEF', '+${(p.rebirthCount * 3)}%', Icons.shield),
                    _prestigeBonus('HP', '+${(p.rebirthCount * 10)}%', Icons.favorite),
                    _prestigeBonus('XP', '+${(p.rebirthCount * 8)}%', Icons.star),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Best records
              Row(
                children: [
                  Expanded(
                    child: _recordCard('Melhor Onda', '${state.bestWave}', Icons.waves),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _recordCard('Melhor Combo', '${state.bestCombo}x', Icons.local_fire_department),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _recordCard('Reliquias', '${state.totalRelicsFound}', Icons.diamond),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _recordCard('Recorde', '${state.highScore}', Icons.emoji_events),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Equipped relics
              Text(
                'RELIQUIAS EQUIPADAS',
                style: GoogleFonts.cinzel(
                  fontSize: 14,
                  color: const Color(0xFFB89B5E),
                  letterSpacing: 2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              if (state.permanentRelics.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111111),
                    border: Border.all(color: const Color(0xFF2A2620)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Nenhuma reliquia equipada.\nColete reliquias durante as partidas!',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cinzel(fontSize: 11, color: const Color(0xFF5A5550)),
                  ),
                )
              else
                ...List.generate(state.permanentRelics.length, (index) {
                  final relicId = state.permanentRelics[index];
                  final relic = allRelics.firstWhere(
                    (r) => r.id == relicId,
                    orElse: () => allRelics.first,
                  );
                  final color = Color(getRelicColor(relic.rarity));
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF111111),
                      border: Border.all(color: color.withAlpha(80)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: color, width: 2),
                          ),
                          child: Center(
                            child: Text(relic.icon, style: const TextStyle(fontSize: 18)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                relic.name,
                                style: GoogleFonts.cinzel(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: color,
                                ),
                              ),
                              Text(
                                relic.description,
                                style: GoogleFonts.cinzel(
                                  fontSize: 9,
                                  color: const Color(0xFF6A6058),
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            state.removePermanentRelic(index);
                            setState(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              border: Border.all(color: const Color(0xFF5A3030)),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(Icons.close, size: 14, color: Color(0xFFAA5555)),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 24),
              // Rebirth button
              GestureDetector(
                onTap: canPrestige
                    ? () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: const Color(0xFF1A1610),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: Color(0xFF5A4F3A)),
                            ),
                            title: Text(
                              'RENASCER?',
                              style: GoogleFonts.cinzel(
                                color: const Color(0xFFB89B5E),
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            content: Text(
                              'Skills e moedas serao resetados.\nVoce ganhara bonus permanentes:\n\n'
                              '• ATK +5%\n• DEF +3%\n• HP +10%\n• XP +8%\n\n'
                              'Reliquias equipadas serao mantidas.',
                              style: GoogleFonts.cinzel(
                                fontSize: 12,
                                color: const Color(0xFF8A8070),
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: Text(
                                  'CANCELAR',
                                  style: GoogleFonts.cinzel(
                                    color: const Color(0xFF6A6058),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  state.performPrestige();
                                  Navigator.pop(ctx);
                                  setState(() {});
                                },
                                child: Text(
                                  'RENASCER',
                                  style: GoogleFonts.cinzel(
                                    color: const Color(0xFFB89B5E),
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                    : null,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: canPrestige ? const Color(0xFF1A1610) : const Color(0xFF0F0F0F),
                    border: Border.all(
                      color: canPrestige ? const Color(0xFFB89B5E) : const Color(0xFF2A2620),
                      width: canPrestige ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: canPrestige
                        ? [
                            BoxShadow(
                              color: const Color(0xFFB89B5E).withAlpha(40),
                              blurRadius: 16,
                              spreadRadius: 2,
                            ),
                          ]
                        : [],
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        size: 28,
                        color: canPrestige ? const Color(0xFFB89B5E) : const Color(0xFF3A3530),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'RENASCER',
                        style: GoogleFonts.cinzel(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: canPrestige ? const Color(0xFFB89B5E) : const Color(0xFF3A3530),
                          letterSpacing: 4,
                        ),
                      ),
                      if (!canPrestige)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Alcance a onda 10 para renascer',
                            style: GoogleFonts.cinzel(
                              fontSize: 9,
                              color: const Color(0xFF4A4540),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _prestigeBonus(String stat, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF6A6058)),
          const SizedBox(width: 8),
          Text(
            stat,
            style: GoogleFonts.cinzel(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF8A8070),
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: GoogleFonts.robotoMono(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: const Color(0xFFB89B5E),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recordCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        border: Border.all(color: const Color(0xFF2A2620)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: const Color(0xFF6A6058)),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.robotoMono(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: const Color(0xFFD4CCC0),
            ),
          ),
          Text(
            label,
            style: GoogleFonts.cinzel(
              fontSize: 9,
              color: const Color(0xFF5A5550),
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    final items = [
      _NavItem(Icons.bolt, 'Skills'),
      _NavItem(Icons.assignment_outlined, 'Missoes'),
      _NavItem(Icons.shield_outlined, 'Inicio'),
      _NavItem(Icons.auto_awesome, 'Prestigio'),
      _NavItem(Icons.palette_outlined, 'Skins'),
    ];
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D0D),
        border: Border(
          top: BorderSide(color: const Color(0xFF2A2620).withOpacity(0.5)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final selected = _currentTab == i;
              return GestureDetector(
                onTap: () => setState(() => _currentTab = i),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        items[i].icon,
                        size: selected ? 22 : 20,
                        color: selected
                            ? const Color(0xFFB89B5E)
                            : const Color(0xFF4A4540),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[i].label,
                        style: GoogleFonts.cinzel(
                          fontSize: 9,
                          fontWeight: selected ? FontWeight.w900 : FontWeight.normal,
                          color: selected
                              ? const Color(0xFFB89B5E)
                              : const Color(0xFF4A4540),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  _NavItem(this.icon, this.label);
}
