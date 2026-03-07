import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/skins.dart';
import '../data/game_state.dart';

class SkinsScreen extends StatefulWidget {
  const SkinsScreen({super.key});

  @override
  State<SkinsScreen> createState() => _SkinsScreenState();
}

class _SkinsScreenState extends State<SkinsScreen> {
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
                    'SKINS',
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
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: allSkins.length,
                  itemBuilder: (ctx, i) => _buildSkinCard(allSkins[i], state),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSkinCard(DragonSkin skin, GameState state) {
    final owned = state.unlockedSkins.contains(skin.id);
    final equipped = state.selectedSkin == skin.id;

    return GestureDetector(
      onTap: () => state.buyOrEquipSkin(skin.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          border: Border.all(
            color: equipped
                ? const Color(0xFF5A4F3A)
                : const Color(0xFF2A2620),
            width: equipped ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: skin.primary.withOpacity(0.7),
                border: Border.all(color: skin.secondary, width: 1.5),
              ),
              child: Center(
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: skin.eye,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              skin.name.toUpperCase(),
              style: GoogleFonts.cinzel(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: const Color(0xFFD4CCC0),
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 8),
            if (equipped)
              Text(
                'EQUIPADO',
                style: GoogleFonts.cinzel(
                  fontSize: 9,
                  color: const Color(0xFFB89B5E),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              )
            else if (owned)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1610),
                  border: Border.all(color: const Color(0xFF3A352E)),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Center(
                  child: Text(
                    'EQUIPAR',
                    style: GoogleFonts.cinzel(
                      fontSize: 9,
                      color: const Color(0xFF8A8078),
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF141414),
                  border: Border.all(color: const Color(0xFF3A352E)),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.diamond_outlined, size: 11, color: Color(0xFF8A7A50)),
                      const SizedBox(width: 4),
                      Text(
                        '${skin.cost}',
                        style: GoogleFonts.robotoMono(
                          fontSize: 10,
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
