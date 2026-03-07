import 'dart:ui';

/// Dragon skin definition
class DragonSkin {
  final String id;
  final String name;
  final Color primary;
  final Color secondary;
  final Color tertiary;
  final Color eye;
  final Color horns;
  final Color glow;
  final int cost;

  const DragonSkin({
    required this.id,
    required this.name,
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.eye,
    required this.horns,
    required this.glow,
    this.cost = 0,
  });
}

/// All available skins
const List<DragonSkin> allSkins = [
  DragonSkin(
    id: 'default',
    name: 'Esmeralda',
    primary: Color(0xFF10B981),
    secondary: Color(0xFF065F46),
    tertiary: Color(0xFF064E3B),
    eye: Color(0xFFEF4444),
    horns: Color(0xFFF59E0B),
    glow: Color(0x8010B981),
  ),
  DragonSkin(
    id: 'fire',
    name: 'Fogo',
    primary: Color(0xFFDC2626),
    secondary: Color(0xFF991B1B),
    tertiary: Color(0xFF7F1D1D),
    eye: Color(0xFFFDE047),
    horns: Color(0xFFF97316),
    glow: Color(0x80EF4444),
    cost: 25,
  ),
  DragonSkin(
    id: 'ice',
    name: 'Gelo',
    primary: Color(0xFF22D3EE),
    secondary: Color(0xFF0E7490),
    tertiary: Color(0xFF164E63),
    eye: Color(0xFFFFFFFF),
    horns: Color(0xFFBAE6FD),
    glow: Color(0x8022D3EE),
    cost: 40,
  ),
  DragonSkin(
    id: 'shadow',
    name: 'Sombra',
    primary: Color(0xFF6366F1),
    secondary: Color(0xFF3730A3),
    tertiary: Color(0xFF312E81),
    eye: Color(0xFFF472B6),
    horns: Color(0xFF818CF8),
    glow: Color(0x806366F1),
    cost: 60,
  ),
  DragonSkin(
    id: 'golden',
    name: 'Dourado',
    primary: Color(0xFFF59E0B),
    secondary: Color(0xFFB45309),
    tertiary: Color(0xFF92400E),
    eye: Color(0xFFFEF3C7),
    horns: Color(0xFFFBBF24),
    glow: Color(0x80F59E0B),
    cost: 100,
  ),
];

DragonSkin getSkinById(String id) {
  return allSkins.firstWhere((s) => s.id == id, orElse: () => allSkins.first);
}
