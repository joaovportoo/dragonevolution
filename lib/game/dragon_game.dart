import 'dart:math';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/game_data.dart';
import '../data/game_state.dart';
import '../data/skins.dart';
import 'components/player.dart';
import 'components/enemy.dart';
import 'components/projectile.dart';
import 'components/pickup.dart';
import 'components/particle_system.dart';

class DragonGame extends FlameGame with HasCollisionDetection, KeyboardEvents { 
  late PlayerDragon player;
  final Random _rng = Random();

  DragonAttributes attributes = DragonAttributes();
  int sessionCoins = 0;
  int sessionKills = 0;
  double sessionTime = 0;
  bool isGameOver = false;
  bool isPaused = false;
  bool isHatching = true;

  double _enemySpawnTimer = 0;
  double _pickupSpawnTimer = 0;
  double _difficultyTimer = 0;
  double _enemySpawnInterval = 3.0;
  int wave = 1;

  double abilityCooldown = 0;
  double abilityCooldownMax = 5.0;

  static const double worldWidth = 1200;
  static const double worldHeight = 1200;

  Vector2 joystickDirection = Vector2.zero();
  bool joystickActiveFromTouch = false;

  final Set<LogicalKeyboardKey> _pressedKeys = {};

  // ── New RPG State ──
  List<String> sessionRelics = [];          // relics collected this session
  bool isBossWave = false;
  int _killsSinceLastHit = 0;              // for no_damage quest
  int _lastSurviveSecond = 0;             // fix survive_3min quest
  String? lastCritMessage;                 // for HUD display
  double critMessageTimer = 0;
  String? lastComboMessage;
  double comboMessageTimer = 0;
  String? lastRelicMessage;
  double relicMessageTimer = 0;

  /// Get player's element based on skin
  ElementType get playerElement => getElementForSkin(GameState.instance.selectedSkin);

  /// Get total crit chance including relics + skills + base
  double get totalCritChance {
    double crit = attributes.critChance;
    // Lucky Strike skill bonus
    final luckyLevel = GameState.instance.getSkillLevel('lucky_strike');
    crit += luckyLevel * 0.08;
    // Relic bonuses
    for (final relicId in [...sessionRelics, ...GameState.instance.permanentRelics]) {
      final relic = allRelics.where((r) => r.id == relicId).firstOrNull;
      if (relic != null) crit += relic.bonuses['critChance'] ?? 0;
    }
    return crit.clamp(0, 0.75);
  }

  /// Get effective attack with all bonuses
  double get effectiveAttack {
    final berserkerLevel = GameState.instance.getSkillLevel('berserker');
    double atk = attributes.getEffectiveAttack(berserkerLevel);
    // Prestige bonus
    atk *= 1 + GameState.instance.prestige.atkBonus / 100;
    // Relic bonuses
    for (final relicId in [...sessionRelics, ...GameState.instance.permanentRelics]) {
      final relic = allRelics.where((r) => r.id == relicId).firstOrNull;
      if (relic != null) atk += relic.bonuses['attack'] ?? 0;
    }
    return atk;
  }

  /// Get effective defense including stone_scale + relics + prestige
  double get effectiveDefense {
    double def = attributes.defense;
    // Stone Scale skill bonus
    final stoneLevel = GameState.instance.getSkillLevel('stone_scale');
    def *= 1 + stoneLevel * 0.10;
    // Prestige bonus
    def *= 1 + GameState.instance.prestige.defBonus / 100;
    // Relic bonuses
    for (final relicId in [...sessionRelics, ...GameState.instance.permanentRelics]) {
      final relic = allRelics.where((r) => r.id == relicId).firstOrNull;
      if (relic != null) def += relic.bonuses['defense'] ?? 0;
    }
    return def;
  }

  /// Apply prestige HP bonus
  void _applyPrestigeBonus() {
    final p = GameState.instance.prestige;
    attributes.maxHp *= 1 + p.hpBonus / 100;
    attributes.hp = attributes.maxHp;
    // Apply relic maxHp bonuses
    for (final relicId in GameState.instance.permanentRelics) {
      final relic = allRelics.where((r) => r.id == relicId).firstOrNull;
      if (relic != null) {
        attributes.maxHp += relic.bonuses['maxHp'] ?? 0;
        attributes.hp = attributes.maxHp;
      }
    }
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {                                                                                  
    _pressedKeys.clear();
    _pressedKeys.addAll(keysPressed);

    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.space ||
         event.logicalKey == LogicalKeyboardKey.keyF)) {
      meleeAttack();
    }
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.keyQ) { 
      useAbility();
    }
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {                                                                                     
      if (isPaused) { resumeGame(); } else { pauseGame(); }
    }

    _updateKeyboardDirection();
    return KeyEventResult.handled;
  }

  void _updateKeyboardDirection() {
    if (joystickActiveFromTouch) return;
    double dx = 0, dy = 0;
    if (_pressedKeys.contains(LogicalKeyboardKey.keyW) || _pressedKeys.contains(LogicalKeyboardKey.arrowUp)) dy -= 1;
    if (_pressedKeys.contains(LogicalKeyboardKey.keyS) || _pressedKeys.contains(LogicalKeyboardKey.arrowDown)) dy += 1;
    if (_pressedKeys.contains(LogicalKeyboardKey.keyA) || _pressedKeys.contains(LogicalKeyboardKey.arrowLeft)) dx -= 1;
    if (_pressedKeys.contains(LogicalKeyboardKey.keyD) || _pressedKeys.contains(LogicalKeyboardKey.arrowRight)) dx += 1;
    if (dx != 0 || dy != 0) {
      final len = sqrt(dx * dx + dy * dy);
      joystickDirection = Vector2(dx / len, dy / len);
    } else if (!joystickActiveFromTouch) {
      joystickDirection = Vector2.zero();
    }
  }

  @override
  Color backgroundColor() => const Color(0xFF080808);

  DragonSkin get currentSkin => getSkinById(GameState.instance.selectedSkin);   

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    camera.viewfinder.anchor = Anchor.center;
    world.add(GameBackground());
    player = PlayerDragon();
    player.position = Vector2(worldWidth / 2, worldHeight / 2);
    world.add(player);
    camera.follow(player);
    _applyPrestigeBonus();

    // Start with egg hatching sequence
    isHatching = true;
    player.startHatching(() {
      isHatching = false;
      if (!overlays.isActive('hud')) overlays.add('hud');
      _spawnEnemies(4);
      _spawnPickups(3);
    });
  }

  @override
  void update(double dt) {
    if (isGameOver || isPaused) return;
    super.update(dt);

    // During hatching, only update components (player animation), skip gameplay
    if (isHatching) return;

    sessionTime += dt;

    // Fix survive_3min: only add 1 per second boundary
    final currentSecond = sessionTime.toInt();
    if (currentSecond > _lastSurviveSecond) {
      GameState.instance.updateQuestProgress('survive_3min', currentSecond - _lastSurviveSecond);
      _lastSurviveSecond = currentSecond;
    }

    if (abilityCooldown > 0) {
      abilityCooldown = (abilityCooldown - dt).clamp(0, abilityCooldownMax);    
    }
    if (_meleeCooldown > 0) {
      _meleeCooldown = (_meleeCooldown - dt).clamp(0, _meleeCooldownMax);       
    }

    // Regen skill
    final regenLevel = GameState.instance.getSkillLevel('regen');
    if (regenLevel > 0 && attributes.hp < attributes.maxHp) {
      attributes.hp = (attributes.hp + regenLevel * 0.5 * dt).clamp(0, attributes.maxHp);
    }

    // Combo timer decay
    if (attributes.comboTimer > 0) {
      attributes.comboTimer -= dt;
      if (attributes.comboTimer <= 0) {
        attributes.resetCombo();
      }
    }

    // Message timers
    if (critMessageTimer > 0) critMessageTimer -= dt;
    if (comboMessageTimer > 0) comboMessageTimer -= dt;
    if (relicMessageTimer > 0) relicMessageTimer -= dt;

    _enemySpawnTimer += dt;
    if (_enemySpawnTimer >= _enemySpawnInterval) {
      _enemySpawnTimer = 0;
      _spawnEnemies(1 + (wave ~/ 3));
    }

    _pickupSpawnTimer += dt;
    if (_pickupSpawnTimer >= 8.0) {
      _pickupSpawnTimer = 0;
      _spawnPickups(1);
    }

    _difficultyTimer += dt;
    if (_difficultyTimer >= 30.0) {
      _difficultyTimer = 0;
      wave++;
      _enemySpawnInterval = (3.0 - wave * 0.15).clamp(1.0, 3.0);
      GameState.instance.updateBestWave(wave);

      // Boss wave every 5 waves
      if (wave % 5 == 0) {
        _triggerBossWave();
      }
    }

    // Apply relic maxHp bonuses (speed bonus is passive in movement)
    _applyRelicSpeedBonus();
  }

  void _applyRelicSpeedBonus() {
    // Speed bonuses from relics are computed in player movement via effectiveSpeed
  }

  /// Get effective speed with relic/prestige bonuses
  double get effectiveSpeed {
    double spd = attributes.speed;
    for (final relicId in [...sessionRelics, ...GameState.instance.permanentRelics]) {
      final relic = allRelics.where((r) => r.id == relicId).firstOrNull;
      if (relic != null) spd += relic.bonuses['speed'] ?? 0;
    }
    return spd;
  }

  void _triggerBossWave() {
    isBossWave = true;
    // Spawn boss(es) based on wave
    final bossTypes = enemyTypes.where((t) => t.minLevel >= 8).toList();
    if (bossTypes.isEmpty) return;

    final bossCount = 1 + (wave ~/ 10);
    for (int i = 0; i < bossCount; i++) {
      final type = bossTypes[_rng.nextInt(bossTypes.length)];
      final enemy = EnemyComponent(type: type, wave: wave);
      final angle = _rng.nextDouble() * 2 * pi;
      final dist = 350.0 + _rng.nextDouble() * 150;
      var spawnPos = player.position + Vector2(cos(angle), sin(angle)) * dist;
      spawnPos.x = spawnPos.x.clamp(50, worldWidth - 50);
      spawnPos.y = spawnPos.y.clamp(50, worldHeight - 50);
      enemy.position = spawnPos;
      world.add(enemy);
    }

    // Boss wave visual feedback
    world.add(BurstParticle(
      pos: player.position.clone(),
      color: const Color(0xFFFF0000),
      count: 30,
    ));
  }

  void _spawnEnemies(int count) {
    final availableTypes = enemyTypes.where((t) => t.minLevel <= attributes.level).toList();
    if (availableTypes.isEmpty) return;
    for (int i = 0; i < count; i++) {
      final type = availableTypes[_rng.nextInt(availableTypes.length)];
      final enemy = EnemyComponent(type: type, wave: wave);
      final angle = _rng.nextDouble() * 2 * pi;
      final dist = 300.0 + _rng.nextDouble() * 200;
      var spawnPos = player.position + Vector2(cos(angle), sin(angle)) * dist;  
      spawnPos.x = spawnPos.x.clamp(50, worldWidth - 50);
      spawnPos.y = spawnPos.y.clamp(50, worldHeight - 50);
      enemy.position = spawnPos;
      world.add(enemy);
    }
  }

  void _spawnPickups(int count) {
    for (int i = 0; i < count; i++) {
      final type = _rng.nextDouble() < 0.3
          ? PickupType.pearl
          : (_rng.nextDouble() < 0.5 ? PickupType.health : PickupType.energy);  
      final pickup = PickupComponent(type: type);
      final angle = _rng.nextDouble() * 2 * pi;
      final dist = 100.0 + _rng.nextDouble() * 300;
      var pos = player.position + Vector2(cos(angle), sin(angle)) * dist;       
      pos.x = pos.x.clamp(50, worldWidth - 50);
      pos.y = pos.y.clamp(50, worldHeight - 50);
      pickup.position = pos;
      world.add(pickup);
    }
  }

  double _meleeCooldown = 0;
  static const double _meleeCooldownMax = 0.35;

  /// Roll for a critical hit
  bool _rollCrit() => _rng.nextDouble() < totalCritChance;

  void meleeAttack() {
    if (isGameOver || isPaused || isHatching || _meleeCooldown > 0) return;
    _meleeCooldown = _meleeCooldownMax;

    double dmg = effectiveAttack;
    bool isCrit = _rollCrit();
    if (isCrit) {
      dmg *= attributes.critMultiplier;
      lastCritMessage = 'CRÍTICO! ${dmg.toInt()}';
      critMessageTimer = 1.5;
    }

    // Apply elemental modifier to melee
    player.performAttack(dmg);
    world.add(BurstParticle(
      pos: player.position + (player.facingDirection.normalized() * player.dragonSize * 0.8),                                                                         
      color: isCrit ? const Color(0xFFFFD700) : const Color(0xFFE0D0A0),
      count: isCrit ? 12 : 4,
    ));
  }

  void useAbility() {
    if (abilityCooldown > 0 || isGameOver || isHatching) return;
    final power = GameState.instance.equippedPower;
    if (power == null) return;

    final level = GameState.instance.getSkillLevel(power);
    GameState.instance.updateQuestProgress('use_ability_5', 1);

    if (power == 'fireball') {
      _fireBreath(level);
      abilityCooldown = 3.0;
      abilityCooldownMax = 3.0;
    } else if (power == 'dash') {
      _performDash(level);
      abilityCooldown = 4.0;
      abilityCooldownMax = 4.0;
    } else if (power == 'elem_breath') {
      _fireBreath(level + 1);
      abilityCooldown = 5.0;
      abilityCooldownMax = 5.0;
    }
  }

  void _fireBreath(int level) {
    if (player.facingDirection.length2 < 0.01) return;
    player.startFireBreath();

    final baseDir = player.facingDirection.normalized();
    final count = 3 + level;
    final spreadAngle = 0.5 + level * 0.1;

    bool isCrit = _rollCrit();
    double dmg = effectiveAttack * (0.8 + level * 0.25);
    if (isCrit) {
      dmg *= attributes.critMultiplier;
      lastCritMessage = 'CRÍTICO! ${dmg.toInt()}';
      critMessageTimer = 1.5;
    }

    for (int i = 0; i < count; i++) {
      final ang = -spreadAngle + (i / (count - 1)) * spreadAngle * 2;
      final dir = Vector2(
        baseDir.x * cos(ang) - baseDir.y * sin(ang),
        baseDir.x * sin(ang) + baseDir.y * cos(ang),
      );
      final proj = Projectile(
        position: player.position + baseDir * (player.dragonSize * 0.5),
        direction: dir,
        damage: dmg,
        speed: 280 + level * 20.0,
        isFireball: true,
      );
      world.add(proj);
    }

    world.add(BurstParticle(
      pos: player.position + baseDir * (player.dragonSize * 0.5),
      color: isCrit ? const Color(0xFFFFD700) : const Color(0xFFFF6600),
      count: isCrit ? 18 : 10,
    ));
  }

  void _performDash(int level) {
    if (player.facingDirection.length == 0) return;
    player.startDash(duration: 0.3 + level * 0.1);
    world.add(BurstParticle(
      pos: player.position.clone(),
      color: const Color(0xFFE0D0A0),
      count: 10,
    ));
  }

  void onEnemyKilled(EnemyComponent enemy) {
    sessionKills++;
    _killsSinceLastHit++;

    // Combo system
    attributes.addCombo();
    if (attributes.comboCount > 0 && attributes.comboCount % 5 == 0) {
      lastComboMessage = 'COMBO x${attributes.comboCount}! (${attributes.comboMultiplier.toStringAsFixed(1)}x)';
      comboMessageTimer = 2.0;
      GameState.instance.updateBestCombo(attributes.comboCount);
    }

    // Apply combo multiplier to rewards
    final comboMult = attributes.comboMultiplier;
    sessionCoins += (enemy.type.coinReward * comboMult).toInt();

    // Calculate XP with prestige bonus
    final xpBonus = 1 + GameState.instance.prestige.xpBonus / 100;
    attributes.xp += (enemy.type.xpReward * xpBonus * comboMult).toInt();

    GameState.instance.totalKills++;
    GameState.instance.updateQuestProgress('kill_10', 1);
    GameState.instance.updateQuestProgress('kill_25', 1);

    // no_damage quest tracking
    if (_killsSinceLastHit >= 5) {
      GameState.instance.updateQuestProgress('no_damage', 1);
      _killsSinceLastHit = 0; // reset after counting
    }

    // Elemental damage bonus text
    final enemyElement = getElementForEnemy(enemy.type.id);
    final elemMult = getElementMultiplier(playerElement, enemyElement);
    if (elemMult > 1.0) {
      // extra XP for elemental advantage
      attributes.xp += (enemy.type.xpReward * 0.25).toInt();
    }

    // Vampirism: heal on kill
    final vampLevel = GameState.instance.getSkillLevel('vampirism');
    if (vampLevel > 0) {
      final healAmount = effectiveAttack * 0.03 * vampLevel;
      attributes.hp = (attributes.hp + healAmount).clamp(0, attributes.maxHp);
    }

    while (attributes.tryLevelUp()) {
      // Apply prestige HP bonus on level up
      attributes.maxHp *= 1 + GameState.instance.prestige.hpBonus / 100;
      attributes.hp = attributes.maxHp;

      world.add(BurstParticle(
        pos: player.position.clone(),
        color: const Color(0xFFD4AF37),
        count: 20,
      ));
      GameState.instance.updateQuestProgress('reach_lvl3', attributes.level);   
      GameState.instance.updateQuestProgress('reach_lvl5', attributes.level);   
    }

    // Drop system with greed_eye bonus
    final greedLevel = GameState.instance.getSkillLevel('greed_eye');
    final treasureLevel = GameState.instance.getSkillLevel('treasure_hunter');
    double dropChance = 0.4 + greedLevel * 0.15;

    if (_rng.nextDouble() < dropChance) {
      final pickup = PickupComponent(
        type: _rng.nextDouble() < 0.5 ? PickupType.pearl : PickupType.health,   
      );
      pickup.position = enemy.position.clone();
      world.add(pickup);
    }

    // Relic drop system
    double relicDropChance = 0.03 + treasureLevel * 0.02; // 3% base + 2% per treasure_hunter level
    // Boss enemies have higher relic drop chance
    if (enemy.type.minLevel >= 8) relicDropChance += 0.15;
    if (enemy.type.id == 'dragon_boss') relicDropChance += 0.25;

    if (_rng.nextDouble() < relicDropChance) {
      _dropRelic(enemy.position.clone());
    }

    // Evolution orb drop (rare, from strong enemies & bosses)
    double evoDropChance = 0.0;
    if (enemy.type.minLevel >= 8) evoDropChance = 0.12;
    else if (enemy.type.minLevel >= 5) evoDropChance = 0.04;
    if (isBossWave) evoDropChance += 0.10;
    if (evoDropChance > 0 && _rng.nextDouble() < evoDropChance) {
      final pickup = PickupComponent(type: PickupType.evolutionOrb);
      pickup.position = enemy.position.clone();
      world.add(pickup);
    }
  }

  void _dropRelic(Vector2 pos) {
    // Choose rarity weighted
    final roll = _rng.nextDouble();
    RelicRarity rarity;
    if (roll < 0.50) {
      rarity = RelicRarity.common;
    } else if (roll < 0.80) {
      rarity = RelicRarity.rare;
    } else if (roll < 0.95) {
      rarity = RelicRarity.epic;
    } else {
      rarity = RelicRarity.legendary;
    }

    final candidates = allRelics.where((r) => r.rarity == rarity).toList();
    if (candidates.isEmpty) return;
    final relic = candidates[_rng.nextInt(candidates.length)];

    // Spawn a relic pickup
    final pickup = PickupComponent(type: PickupType.relic, relicId: relic.id);
    pickup.position = pos;
    world.add(pickup);
  }

  /// Called when player collects an evolution orb
  void onEvolutionOrbCollected() {
    if (player.currentStage == DragonStage.ancient) {
      // Already max stage, give XP instead
      attributes.xp += 50;
      lastRelicMessage = '✨ Orbe Absorvido (+50 XP)';
      relicMessageTimer = 2.0;
      return;
    }
    player.startEvolution(() {
      player.advanceStage();
      world.add(BurstParticle(
        pos: player.position.clone(),
        color: const Color(0xFFFFD700),
        count: 40,
      ));
      final stageName = _getStageName(player.currentStage);
      lastRelicMessage = '⭐ Evolução! $stageName';
      relicMessageTimer = 3.0;
    });
  }

  String _getStageName(DragonStage stage) {
    switch (stage) {
      case DragonStage.hatchling: return 'Filhote';
      case DragonStage.young: return 'Jovem';
      case DragonStage.adult: return 'Adulto';
      case DragonStage.elder: return 'Ancião';
      case DragonStage.ancient: return 'Ancestral';
    }
  }

  /// Called when player collects a relic pickup
  void onRelicCollected(String relicId) {
    final relic = allRelics.where((r) => r.id == relicId).firstOrNull;
    if (relic == null) return;

    sessionRelics.add(relicId);
    GameState.instance.totalRelicsFound++;

    // Apply immediate HP bonus
    final hpBonus = relic.bonuses['maxHp'] ?? 0;
    if (hpBonus > 0) {
      attributes.maxHp += hpBonus;
      attributes.hp = (attributes.hp + hpBonus).clamp(0, attributes.maxHp);
    }

    lastRelicMessage = '${relic.icon} ${relic.name} (${getRelicRarityName(relic.rarity)})';
    relicMessageTimer = 3.0;

    // Visual feedback based on rarity
    Color burstColor;
    int burstCount;
    switch (relic.rarity) {
      case RelicRarity.common: burstColor = const Color(0xFF9CA3AF); burstCount = 8; break;
      case RelicRarity.rare: burstColor = const Color(0xFF3B82F6); burstCount = 14; break;
      case RelicRarity.epic: burstColor = const Color(0xFFA855F7); burstCount = 20; break;
      case RelicRarity.legendary: burstColor = const Color(0xFFF59E0B); burstCount = 30; break;
    }

    world.add(BurstParticle(
      pos: player.position.clone(),
      color: burstColor,
      count: burstCount,
    ));
  }

  void onPlayerHit(double damage) {
    // Reset kill streak for no_damage quest
    _killsSinceLastHit = 0;
    // Reset combo on taking damage
    attributes.resetCombo();

    // Apply stone_scale and relic defense bonuses
    final effectiveDef = effectiveDefense;
    final effectiveDamage = (damage - effectiveDef * 0.5).clamp(1, 999);

    // Elemental defense (if enemy has elemental advantage, take more)
    attributes.hp -= effectiveDamage;

    world.add(BurstParticle(
      pos: player.position.clone(),
      color: Colors.red,
      count: 8,
    ));

    // Thorns skill: reflect damage back to nearby enemies
    final thornsLevel = GameState.instance.getSkillLevel('thorns');
    if (thornsLevel > 0) {
      final reflectDamage = effectiveDamage * 0.15 * thornsLevel;
      final nearbyEnemies = world.children.whereType<EnemyComponent>()
          .where((e) => e.position.distanceTo(player.position) < 100)
          .toList();
      for (final enemy in nearbyEnemies) {
        enemy.takeDamage(reflectDamage);
        world.add(BurstParticle(
          pos: enemy.position.clone(),
          color: const Color(0xFF8B5CF6),
          count: 4,
        ));
      }
    }

    if (attributes.hp <= 0) {
      attributes.hp = 0;
      gameOver();
    }
  }

  void gameOver() {
    if (isGameOver) return;
    isGameOver = true;
    final score = sessionKills * 10 + attributes.level * 50 + (wave * 25);
    GameState.instance.addCoins(sessionCoins);
    GameState.instance.updateHighScore(score);
    GameState.instance.updateBestWave(wave);
    GameState.instance.updateBestCombo(attributes.comboCount);
    GameState.instance.save();
    overlays.add('gameOver');
  }

  void pauseGame() {
    if (isGameOver) return;
    isPaused = true;
    overlays.add('pause');
  }

  void resumeGame() {
    isPaused = false;
    overlays.remove('pause');
  }

  void restartGame() {
    world.children.whereType<EnemyComponent>().toList().forEach((e) => e.removeFromParent());                                                                       
    world.children.whereType<Projectile>().toList().forEach((e) => e.removeFromParent());                                                                           
    world.children.whereType<PickupComponent>().toList().forEach((e) => e.removeFromParent());                                                                      
    world.children.whereType<BurstParticle>().toList().forEach((e) => e.removeFromParent());                                                                    
    attributes = DragonAttributes();
    sessionCoins = 0;
    sessionKills = 0;
    sessionTime = 0;
    isGameOver = false;
    isPaused = false;
    isHatching = false;
    wave = 1;
    isBossWave = false;
    _enemySpawnInterval = 3.0;
    _enemySpawnTimer = 0;
    _pickupSpawnTimer = 0;
    _difficultyTimer = 0;
    abilityCooldown = 0;
    _meleeCooldown = 0;
    _killsSinceLastHit = 0;
    _lastSurviveSecond = 0;
    critMessageTimer = 0;
    comboMessageTimer = 0;
    relicMessageTimer = 0;
    sessionRelics = [];
    joystickDirection = Vector2.zero();

    player.position = Vector2(worldWidth / 2, worldHeight / 2);
    player.resetDash();

    _applyPrestigeBonus();

    overlays.remove('gameOver');
    overlays.remove('pause');
    if (!overlays.isActive('hud')) overlays.add('hud');

    _spawnEnemies(4);
    _spawnPickups(3);
  }
}

class GameBackground extends Component with HasGameRef<DragonGame> {
  Sprite? bgSprite;

  @override
  Future<void> onLoad() async {
    bgSprite = await gameRef.loadSprite('map_tile_grass.png');
  }

  @override
  void render(Canvas canvas) {
    if (bgSprite != null) {
      final tileSize = 128.0;
      for (double x = 0; x < DragonGame.worldWidth; x += tileSize) {
        for (double y = 0; y < DragonGame.worldHeight; y += tileSize) {
          bgSprite!.render(canvas, position: Vector2(x, y), size: Vector2(tileSize, tileSize));                                                                         
        }
      }
    }

    final borderPaint = Paint()
      ..color = const Color(0xFF3A352E)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, DragonGame.worldWidth, DragonGame.worldHeight),       
      borderPaint,
    );

    final innerBorder = Paint()
      ..color = const Color(0xFF2A2520)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawRect(
      Rect.fromLTWH(4, 4, DragonGame.worldWidth - 8, DragonGame.worldHeight - 8),
      innerBorder,
    );
  }
}
