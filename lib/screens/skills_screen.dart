import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/game_data.dart';
import '../data/game_state.dart';

class SkillsScreen extends StatefulWidget {
  const SkillsScreen({super.key});

  @override
  State<SkillsScreen> createState() => _SkillsScreenState();
}

class _SkillsScreenState extends State<SkillsScreen> {
  @override
  void initState() {
    super.initState();
    GameState.instance.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    GameState.instance.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = GameState.instance;
    return Container(
      color: const Color(0xFF0D0D0D),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'HABILIDADES',
                    style: GoogleFonts.cinzel(
                      fontSize: 20,
                      color: const Color(0xFFB89B5E),
                      letterSpacing: 3,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  _coinChip(state.coins),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: skillTree.map((branch) => _buildBranch(branch, state)).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBranch(SkillBranch branch, GameState state) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(branch.icon, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Text(
                branch.name.toUpperCase(),
                style: GoogleFonts.cinzel(
                  fontSize: 13,
                  color: const Color(0xFF8A8078),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...branch.skills.map((skill) => _buildSkillCard(skill, branch, state)),
        ],
      ),
    );
  }

  Widget _buildSkillCard(Skill skill, SkillBranch branch, GameState state) {
    final lvl = state.getSkillLevel(skill.id);
    final maxed = lvl >= skill.maxLevel;
    final canUp = state.canUpgradeSkill(skill.id);
    final locked = skill.requires != null && state.getSkillLevel(skill.requires!) < 1;
    final isEquipGroup = skill.equipGroup == 'active';
    final isEquipped = state.equippedPower == skill.id;
    final cost = !maxed && lvl < skill.costs.length ? skill.costs[lvl] : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        border: Border.all(
          color: maxed
              ? const Color(0xFF5A4F3A)
              : locked
                  ? const Color(0xFF1A1A1A)
                  : const Color(0xFF2A2620),
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF1A1610),
              border: Border.all(color: const Color(0xFF2A2620)),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(skill.icon, style: const TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      skill.name,
                      style: GoogleFonts.cinzel(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFD4CCC0),
                      ),
                    ),
                    if (lvl > 0)
                      Text(
                        '  Lv.$lvl',
                        style: GoogleFonts.robotoMono(
                          fontSize: 10,
                          color: const Color(0xFFB89B5E),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
                Text(
                  skill.description,
                  style: GoogleFonts.cinzel(
                    fontSize: 9,
                    color: const Color(0xFF5A5550),
                  ),
                ),
                if (isEquipGroup && lvl > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: isEquipped
                        ? Text(
                            'EQUIPADO',
                            style: GoogleFonts.cinzel(
                              fontSize: 9,
                              color: const Color(0xFFB89B5E),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          )
                        : GestureDetector(
                            onTap: () => state.equipPower(skill.id),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A1610),
                                border: Border.all(color: const Color(0xFF3A352E)),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'EQUIPAR',
                                style: GoogleFonts.cinzel(
                                  fontSize: 8,
                                  color: const Color(0xFF8A8078),
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                          ),
                  ),
              ],
            ),
          ),
          if (maxed)
            Text(
              'MAX',
              style: GoogleFonts.cinzel(
                fontSize: 10,
                color: const Color(0xFFB89B5E),
                fontWeight: FontWeight.w900,
              ),
            )
          else if (locked)
            Icon(Icons.lock_outline, size: 16, color: const Color(0xFF3A3A3A))
          else
            GestureDetector(
              onTap: canUp ? () => state.upgradeSkill(skill.id) : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: canUp
                      ? const Color(0xFF1A1610)
                      : const Color(0xFF111111),
                  border: Border.all(
                    color: canUp
                        ? const Color(0xFF5A4F3A)
                        : const Color(0xFF2A2620),
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.diamond_outlined, size: 11,
                        color: canUp ? const Color(0xFFB89B5E) : const Color(0xFF4A4540)),
                    const SizedBox(width: 4),
                    Text(
                      '$cost',
                      style: GoogleFonts.robotoMono(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: canUp ? const Color(0xFFD4CCC0) : const Color(0xFF4A4540),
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

  Widget _coinChip(int coins) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        border: Border.all(color: const Color(0xFF2A2620)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.diamond_outlined, size: 12, color: Color(0xFF8A7A50)),
          const SizedBox(width: 4),
          Text(
            '$coins',
            style: GoogleFonts.robotoMono(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: const Color(0xFFD4CCC0),
            ),
          ),
        ],
      ),
    );
  }
}
