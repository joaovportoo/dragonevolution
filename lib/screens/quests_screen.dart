import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/game_data.dart';
import '../data/game_state.dart';

class QuestsScreen extends StatefulWidget {
  const QuestsScreen({super.key});

  @override
  State<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends State<QuestsScreen> {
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
                    'MISSOES',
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
              const SizedBox(height: 6),
              Text(
                'Missoes renovam diariamente. Complete para ganhar gemas.',
                style: GoogleFonts.cinzel(
                  fontSize: 9,
                  color: const Color(0xFF5A5550),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: state.quests.map((q) {
                    final tpl = questTemplates.where((t) => t.id == q.id).firstOrNull;
                    if (tpl == null) return const SizedBox.shrink();
                    return _buildQuestCard(q, tpl, state);
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestCard(QuestProgress quest, QuestTemplate tpl, GameState state) {
    final pct = tpl.target > 0 ? (quest.progress / tpl.target).clamp(0.0, 1.0) : 0.0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        border: Border.all(
          color: quest.claimed
              ? const Color(0xFF3A5A3A)
              : const Color(0xFF2A2620),
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tpl.text,
                      style: GoogleFonts.cinzel(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFD4CCC0),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${quest.progress}/${tpl.target} ${tpl.unit}',
                      style: GoogleFonts.robotoMono(
                        fontSize: 9,
                        color: const Color(0xFF6A6058),
                      ),
                    ),
                  ],
                ),
              ),
              if (quest.claimed)
                Text(
                  'RESGATADO',
                  style: GoogleFonts.cinzel(
                    fontSize: 9,
                    color: const Color(0xFF5A8A5A),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                )
              else if (quest.completed)
                GestureDetector(
                  onTap: () => state.claimQuest(quest.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1610),
                      border: Border.all(color: const Color(0xFF5A4F3A)),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.diamond_outlined, size: 11, color: Color(0xFFB89B5E)),
                        const SizedBox(width: 4),
                        Text(
                          '+${tpl.reward}',
                          style: GoogleFonts.robotoMono(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFD4CCC0),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFF1A1610),
              borderRadius: BorderRadius.circular(2),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: pct,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF7A6820),
                  borderRadius: BorderRadius.circular(2),
                ),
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
