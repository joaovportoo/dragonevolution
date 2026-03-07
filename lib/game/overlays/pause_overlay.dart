import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../dragon_game.dart';

class PauseOverlay extends StatelessWidget {
  final DragonGame game;
  const PauseOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xDD000000),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'PAUSADO',
              style: GoogleFonts.cinzel(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: const Color(0xFFB89B5E),
                letterSpacing: 6,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'O dragao aguarda...',
              style: GoogleFonts.cinzel(
                fontSize: 12,
                color: const Color(0xFF5A5550),
              ),
            ),
            const SizedBox(height: 30),
            GestureDetector(
              onTap: () => game.resumeGame(),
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
                    'CONTINUAR',
                    style: GoogleFonts.cinzel(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFFD4CCC0),
                      letterSpacing: 4,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () {
                game.resumeGame();
                Navigator.of(context).pop();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 10),
                width: 240,
                decoration: BoxDecoration(
                  color: const Color(0xFF141414),
                  border: Border.all(color: const Color(0xFF4A2020)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    'SAIR',
                    style: GoogleFonts.cinzel(
                      fontSize: 11,
                      color: const Color(0xFF8B4040),
                      letterSpacing: 3,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
