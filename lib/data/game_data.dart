/// Skill definition
class Skill {
  final String id;
  final String name;
  final String description;
  final String icon;
  final int maxLevel;
  final List<int> costs;
  final String? requires;
  final String? equipGroup;

  const Skill({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.maxLevel,
    required this.costs,
    this.requires,
    this.equipGroup,
  });
}

/// Skill branch
class SkillBranch {
  final String id;
  final String name;
  final String icon;
  final int color;
  final List<Skill> skills;

  const SkillBranch({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.skills,
  });
}

/// All skill branches
final List<SkillBranch> skillTree = [
  SkillBranch(
    id: 'survival',
    name: 'Sobrevivência',
    icon: '🛡️',
    color: 0xFF22C55E,
    skills: [
      Skill(
        id: 'stone_scale',
        name: 'Escama de Pedra',
        description: '+10% Defesa por nível',
        icon: '🪨',
        maxLevel: 3,
        costs: [8, 15, 25],
      ),
      Skill(
        id: 'regen',
        name: 'Regeneração',
        description: 'Recupera HP ao longo do tempo',
        icon: '💚',
        maxLevel: 3,
        costs: [10, 18, 30],
        requires: 'stone_scale',
      ),
      Skill(
        id: 'vampirism',
        name: 'Vampirismo',
        description: 'Cura 3% do dano causado por nível',
        icon: '🩸',
        maxLevel: 3,
        costs: [15, 25, 40],
        requires: 'regen',
      ),
      Skill(
        id: 'thorns',
        name: 'Espinhos',
        description: 'Reflete 15% do dano recebido por nível',
        icon: '🌵',
        maxLevel: 2,
        costs: [12, 22],
        requires: 'stone_scale',
      ),
    ],
  ),
  SkillBranch(
    id: 'fortune',
    name: 'Fortuna',
    icon: '💎',
    color: 0xFFA855F7,
    skills: [
      Skill(
        id: 'greed_eye',
        name: 'Olhar de Ganância',
        description: '+15% chance de drop raro',
        icon: '👁️',
        maxLevel: 3,
        costs: [8, 14, 22],
      ),
      Skill(
        id: 'dragon_magnet',
        name: 'Ímã Dracónico',
        description: 'Coleta itens a maior distância',
        icon: '🧲',
        maxLevel: 1,
        costs: [18],
        requires: 'greed_eye',
      ),
      Skill(
        id: 'lucky_strike',
        name: 'Golpe de Sorte',
        description: '+8% chance de crítico por nível',
        icon: '🍀',
        maxLevel: 3,
        costs: [10, 20, 35],
        requires: 'greed_eye',
      ),
      Skill(
        id: 'treasure_hunter',
        name: 'Caçador de Tesouros',
        description: '+20% chance de relíquia por nível',
        icon: '🗝️',
        maxLevel: 2,
        costs: [20, 35],
        requires: 'dragon_magnet',
      ),
    ],
  ),
  SkillBranch(
    id: 'power',
    name: 'Poder',
    icon: '⚔️',
    color: 0xFFEF4444,
    skills: [
      Skill(
        id: 'fireball',
        name: 'Bola de Fogo',
        description: 'Projétil de longo alcance',
        icon: '🔥',
        maxLevel: 3,
        costs: [12, 20, 35],
        equipGroup: 'active',
      ),
      Skill(
        id: 'dash',
        name: 'Arremetida',
        description: 'Avança com invulnerabilidade',
        icon: '💨',
        maxLevel: 2,
        costs: [15, 28],
        equipGroup: 'active',
      ),
      Skill(
        id: 'elem_breath',
        name: 'Sopro Elemental',
        description: 'Dano em área à frente',
        icon: '🌊',
        maxLevel: 2,
        costs: [20, 40],
        equipGroup: 'active',
        requires: 'fireball',
      ),
      Skill(
        id: 'berserker',
        name: 'Berserker',
        description: '+2% ATK por 1% HP perdido',
        icon: '😡',
        maxLevel: 2,
        costs: [18, 32],
      ),
    ],
  ),
];

/// Dragon attributes
class DragonAttributes {
  double hp;
  double maxHp;
  double attack;
  double defense;
  double speed;
  int level;
  int xp;
  int xpToNext;

  // ── RPG Mechanics ──
  double critChance;     // 0.0 to 1.0
  double critMultiplier; // default 2.0x
  int comboCount;        // kills without taking damage
  double comboTimer;     // resets combo after 5s of no kills
  double comboMultiplier; // XP/coin bonus from combo

  DragonAttributes({
    this.hp = 100,
    this.maxHp = 100,
    this.attack = 10,
    this.defense = 5,
    this.speed = 150,
    this.level = 1,
    this.xp = 0,
    this.xpToNext = 50,
    this.critChance = 0.05,
    this.critMultiplier = 2.0,
    this.comboCount = 0,
    this.comboTimer = 0,
    this.comboMultiplier = 1.0,
  });

  DragonAttributes copyWith({
    double? hp,
    double? maxHp,
    double? attack,
    double? defense,
    double? speed,
    int? level,
    int? xp,
    int? xpToNext,
  }) {
    return DragonAttributes(
      hp: hp ?? this.hp,
      maxHp: maxHp ?? this.maxHp,
      attack: attack ?? this.attack,
      defense: defense ?? this.defense,
      speed: speed ?? this.speed,
      level: level ?? this.level,
      xp: xp ?? this.xp,
      xpToNext: xpToNext ?? this.xpToNext,
    );
  }

  /// Check if can level up, returns true if leveled
  bool tryLevelUp() {
    if (xp >= xpToNext) {
      xp -= xpToNext;
      level++;
      xpToNext = (50 * level * 1.3).toInt();
      maxHp += 15;
      hp = maxHp;
      attack += 3;
      defense += 2;
      speed += 5;
      // Small crit chance boost per level
      critChance = (critChance + 0.005).clamp(0, 0.75);
      return true;
    }
    return false;
  }

  /// Get effective attack with berserker bonus
  double getEffectiveAttack(int berserkerLevel) {
    if (berserkerLevel <= 0 || hp >= maxHp) return attack;
    final hpPercent = hp / maxHp;
    final missingHpPercent = 1.0 - hpPercent;
    // +2% ATK per 1% HP missing, per level
    final bonus = 1.0 + (missingHpPercent * 2.0 * berserkerLevel);
    return attack * bonus;
  }

  /// Reset combo
  void resetCombo() {
    comboCount = 0;
    comboTimer = 0;
    comboMultiplier = 1.0;
  }

  /// Increment combo
  void addCombo() {
    comboCount++;
    comboTimer = 5.0; // 5 seconds to maintain combo
    // Every 5 kills increases multiplier
    comboMultiplier = 1.0 + (comboCount ~/ 5) * 0.25;
    if (comboMultiplier > 3.0) comboMultiplier = 3.0;
  }
}

// ── Relic / Equipment System ──

enum RelicRarity { common, rare, epic, legendary }

class RelicDef {
  final String id;
  final String name;
  final String description;
  final String icon;
  final RelicRarity rarity;
  final Map<String, double> bonuses; // e.g. {'attack': 5, 'critChance': 0.05}

  const RelicDef({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.rarity,
    required this.bonuses,
  });
}

final List<RelicDef> allRelics = [
  // Common
  RelicDef(
    id: 'iron_fang', name: 'Presa de Ferro',
    description: '+5 Ataque',
    icon: '🦷', rarity: RelicRarity.common,
    bonuses: {'attack': 5},
  ),
  RelicDef(
    id: 'stone_shell', name: 'Concha de Pedra',
    description: '+5 Defesa',
    icon: '🐚', rarity: RelicRarity.common,
    bonuses: {'defense': 5},
  ),
  RelicDef(
    id: 'swift_feather', name: 'Pena Veloz',
    description: '+20 Velocidade',
    icon: '🪶', rarity: RelicRarity.common,
    bonuses: {'speed': 20},
  ),
  RelicDef(
    id: 'vital_heart', name: 'Coração Vital',
    description: '+25 HP Máximo',
    icon: '❤️', rarity: RelicRarity.common,
    bonuses: {'maxHp': 25},
  ),
  // Rare
  RelicDef(
    id: 'dragons_eye', name: 'Olho do Dragão',
    description: '+8% Chance Crítica',
    icon: '👁️‍🗨️', rarity: RelicRarity.rare,
    bonuses: {'critChance': 0.08},
  ),
  RelicDef(
    id: 'flame_core', name: 'Núcleo Flamejante',
    description: '+10 ATK, +10 HP',
    icon: '🔮', rarity: RelicRarity.rare,
    bonuses: {'attack': 10, 'maxHp': 10},
  ),
  RelicDef(
    id: 'moon_pendant', name: 'Pingente Lunar',
    description: '+8 DEF, +15 SPD',
    icon: '🌙', rarity: RelicRarity.rare,
    bonuses: {'defense': 8, 'speed': 15},
  ),
  // Epic
  RelicDef(
    id: 'ancient_scale', name: 'Escama Ancestral',
    description: '+15 ATK, +10 DEF, +50 HP',
    icon: '🐉', rarity: RelicRarity.epic,
    bonuses: {'attack': 15, 'defense': 10, 'maxHp': 50},
  ),
  RelicDef(
    id: 'storm_crystal', name: 'Cristal da Tempestade',
    description: '+12 ATK, +25 SPD, +5% Crit',
    icon: '⚡', rarity: RelicRarity.epic,
    bonuses: {'attack': 12, 'speed': 25, 'critChance': 0.05},
  ),
  // Legendary
  RelicDef(
    id: 'dragon_crown', name: 'Coroa do Dragão',
    description: '+20 ATK, +15 DEF, +75 HP, +10% Crit',
    icon: '👑', rarity: RelicRarity.legendary,
    bonuses: {'attack': 20, 'defense': 15, 'maxHp': 75, 'critChance': 0.10},
  ),
];

int getRelicColor(RelicRarity rarity) {
  switch (rarity) {
    case RelicRarity.common: return 0xFF9CA3AF;
    case RelicRarity.rare: return 0xFF3B82F6;
    case RelicRarity.epic: return 0xFFA855F7;
    case RelicRarity.legendary: return 0xFFF59E0B;
  }
}

String getRelicRarityName(RelicRarity rarity) {
  switch (rarity) {
    case RelicRarity.common: return 'Comum';
    case RelicRarity.rare: return 'Raro';
    case RelicRarity.epic: return 'Épico';
    case RelicRarity.legendary: return 'Lendário';
  }
}

// ── Elemental System ──

enum ElementType { neutral, fire, ice, shadow, light }

class ElementInfo {
  final ElementType type;
  final String name;
  final String icon;
  final int color;
  final ElementType strongAgainst;
  final ElementType weakAgainst;

  const ElementInfo({
    required this.type,
    required this.name,
    required this.icon,
    required this.color,
    required this.strongAgainst,
    required this.weakAgainst,
  });
}

final Map<ElementType, ElementInfo> elementData = {
  ElementType.neutral: ElementInfo(
    type: ElementType.neutral, name: 'Neutro', icon: '⚪',
    color: 0xFF9CA3AF, strongAgainst: ElementType.neutral, weakAgainst: ElementType.neutral,
  ),
  ElementType.fire: ElementInfo(
    type: ElementType.fire, name: 'Fogo', icon: '🔥',
    color: 0xFFEF4444, strongAgainst: ElementType.ice, weakAgainst: ElementType.ice,
  ),
  ElementType.ice: ElementInfo(
    type: ElementType.ice, name: 'Gelo', icon: '❄️',
    color: 0xFF22D3EE, strongAgainst: ElementType.shadow, weakAgainst: ElementType.fire,
  ),
  ElementType.shadow: ElementInfo(
    type: ElementType.shadow, name: 'Sombra', icon: '🌑',
    color: 0xFF6366F1, strongAgainst: ElementType.light, weakAgainst: ElementType.ice,
  ),
  ElementType.light: ElementInfo(
    type: ElementType.light, name: 'Luz', icon: '✨',
    color: 0xFFFBBF24, strongAgainst: ElementType.fire, weakAgainst: ElementType.shadow,
  ),
};

/// Get elemental damage multiplier
double getElementMultiplier(ElementType attacker, ElementType defender) {
  if (attacker == ElementType.neutral || defender == ElementType.neutral) return 1.0;
  final info = elementData[attacker]!;
  if (info.strongAgainst == defender) return 1.5; // Super effective
  if (info.weakAgainst == defender) return 0.7;   // Not very effective
  return 1.0;
}

/// Map skin to element
ElementType getElementForSkin(String skinId) {
  switch (skinId) {
    case 'fire': return ElementType.fire;
    case 'ice': return ElementType.ice;
    case 'shadow': return ElementType.shadow;
    case 'golden': return ElementType.light;
    default: return ElementType.neutral;
  }
}

/// Map enemy to element
ElementType getElementForEnemy(String enemyId) {
  switch (enemyId) {
    case 'bat': return ElementType.shadow;
    case 'golem': return ElementType.neutral;
    case 'demon': return ElementType.fire;
    case 'dragon_boss': return ElementType.fire;
    case 'skeleton': return ElementType.ice;
    default: return ElementType.neutral;
  }
}

// ── Prestige / Rebirth System ──

class PrestigeData {
  final int rebirthCount;
  final double atkBonus;     // % per rebirth
  final double defBonus;
  final double hpBonus;
  final double xpBonus;      // % more XP per rebirth

  const PrestigeData({
    this.rebirthCount = 0,
    this.atkBonus = 0,
    this.defBonus = 0,
    this.hpBonus = 0,
    this.xpBonus = 0,
  });

  PrestigeData rebirth() {
    return PrestigeData(
      rebirthCount: rebirthCount + 1,
      atkBonus: atkBonus + 5,      // +5% ATK per rebirth
      defBonus: defBonus + 3,      // +3% DEF per rebirth
      hpBonus: hpBonus + 10,       // +10% HP per rebirth
      xpBonus: xpBonus + 8,        // +8% XP per rebirth
    );
  }

  Map<String, dynamic> toMap() => {
    'rebirthCount': rebirthCount,
    'atkBonus': atkBonus,
    'defBonus': defBonus,
    'hpBonus': hpBonus,
    'xpBonus': xpBonus,
  };

  factory PrestigeData.fromMap(Map<String, dynamic> map) => PrestigeData(
    rebirthCount: map['rebirthCount'] ?? 0,
    atkBonus: (map['atkBonus'] ?? 0).toDouble(),
    defBonus: (map['defBonus'] ?? 0).toDouble(),
    hpBonus: (map['hpBonus'] ?? 0).toDouble(),
    xpBonus: (map['xpBonus'] ?? 0).toDouble(),
  );
}

/// Enemy type definitions
class EnemyType {
  final String id;
  final String name;
  final double hp;
  final double attack;
  final double defense;
  final double speed;
  final double size;
  final int xpReward;
  final int coinReward;
  final int color;
  final int minLevel;

  const EnemyType({
    required this.id,
    required this.name,
    required this.hp,
    required this.attack,
    required this.defense,
    required this.speed,
    required this.size,
    required this.xpReward,
    required this.coinReward,
    required this.color,
    this.minLevel = 1,
  });
}

final List<EnemyType> enemyTypes = [
  EnemyType(
    id: 'slime',
    name: 'Slime',
    hp: 20,
    attack: 5,
    defense: 1,
    speed: 40,
    size: 18,
    xpReward: 10,
    coinReward: 1,
    color: 0xFF22C55E,
  ),
  EnemyType(
    id: 'bat',
    name: 'Morcego',
    hp: 15,
    attack: 8,
    defense: 0,
    speed: 80,
    size: 16,
    xpReward: 15,
    coinReward: 1,
    color: 0xFF6366F1,
  ),
  EnemyType(
    id: 'skeleton',
    name: 'Esqueleto',
    hp: 40,
    attack: 12,
    defense: 5,
    speed: 50,
    size: 22,
    xpReward: 25,
    coinReward: 3,
    color: 0xFFE2E8F0,
    minLevel: 3,
  ),
  EnemyType(
    id: 'golem',
    name: 'Golem',
    hp: 80,
    attack: 18,
    defense: 15,
    speed: 25,
    size: 30,
    xpReward: 50,
    coinReward: 5,
    color: 0xFF78716C,
    minLevel: 5,
  ),
  EnemyType(
    id: 'demon',
    name: 'Demônio',
    hp: 120,
    attack: 25,
    defense: 10,
    speed: 60,
    size: 28,
    xpReward: 80,
    coinReward: 10,
    color: 0xFFDC2626,
    minLevel: 8,
  ),
  EnemyType(
    id: 'dragon_boss',
    name: 'Dragão Ancião',
    hp: 250,
    attack: 35,
    defense: 20,
    speed: 45,
    size: 40,
    xpReward: 200,
    coinReward: 25,
    color: 0xFFF59E0B,
    minLevel: 10,
  ),
];

/// Quest template
class QuestTemplate {
  final String id;
  final String text;
  final int target;
  final String unit;
  final int reward;
  final String icon;

  const QuestTemplate({
    required this.id,
    required this.text,
    required this.target,
    required this.unit,
    required this.reward,
    required this.icon,
  });
}

final List<QuestTemplate> questTemplates = [
  QuestTemplate(id: 'kill_10', text: 'Elimine 10 inimigos', target: 10, unit: 'kills', reward: 8, icon: '⚔️'),
  QuestTemplate(id: 'kill_25', text: 'Elimine 25 inimigos', target: 25, unit: 'kills', reward: 15, icon: '💀'),
  QuestTemplate(id: 'reach_lvl3', text: 'Alcance nível 3', target: 3, unit: 'nível', reward: 10, icon: '⬆️'),
  QuestTemplate(id: 'reach_lvl5', text: 'Alcance nível 5', target: 5, unit: 'nível', reward: 20, icon: '🌟'),
  QuestTemplate(id: 'collect_20', text: 'Colecione 20 pérolas', target: 20, unit: 'pérolas', reward: 6, icon: '💎'),
  QuestTemplate(id: 'survive_3min', text: 'Sobreviva por 3 minutos', target: 180, unit: 's', reward: 12, icon: '⏱️'),
  QuestTemplate(id: 'use_ability_5', text: 'Use habilidades 5 vezes', target: 5, unit: 'usos', reward: 8, icon: '🎯'),
  QuestTemplate(id: 'no_damage', text: 'Mate 5 sem levar dano', target: 5, unit: 'kills', reward: 15, icon: '🏆'),
];
