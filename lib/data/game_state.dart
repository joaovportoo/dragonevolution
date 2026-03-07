import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'game_data.dart';

/// Persistent game state singleton
class GameState extends ChangeNotifier {
  static final GameState instance = GameState._();
  GameState._();

  int coins = 0;
  int highScore = 0;
  int totalKills = 0;
  List<String> unlockedSkins = ['default'];
  String selectedSkin = 'default';
  Map<String, int> skills = {};
  String? equippedPower;
  List<QuestProgress> quests = [];
  String? questDay;

  // ── New RPG State ──
  List<String> collectedRelics = [];       // relic IDs collected in current session
  List<String> permanentRelics = [];       // relics kept across sessions (max 3)
  PrestigeData prestige = const PrestigeData();
  int bestCombo = 0;
  int bestWave = 0;
  int totalRelicsFound = 0;

  /// Load state from shared preferences
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString('dragonState');
      if (data != null) {
        final map = jsonDecode(data) as Map<String, dynamic>;
        coins = map['coins'] ?? 0;
        highScore = map['highScore'] ?? 0;
        totalKills = map['totalKills'] ?? 0;
        unlockedSkins = List<String>.from(map['unlockedSkins'] ?? ['default']);
        selectedSkin = map['selectedSkin'] ?? 'default';
        skills = Map<String, int>.from(map['skills'] ?? {});
        equippedPower = map['equippedPower'];
        questDay = map['questDay'];
        if (map['quests'] != null) {
          quests = (map['quests'] as List)
              .map((q) => QuestProgress.fromMap(q))
              .toList();
        }
        // New RPG data
        permanentRelics = List<String>.from(map['permanentRelics'] ?? []);
        if (map['prestige'] != null) {
          prestige = PrestigeData.fromMap(map['prestige']);
        }
        bestCombo = map['bestCombo'] ?? 0;
        bestWave = map['bestWave'] ?? 0;
        totalRelicsFound = map['totalRelicsFound'] ?? 0;
      }
    } catch (_) {}
    // Ensure player always has fireball level 1 as a starter ability
    if (!skills.containsKey('fireball') || skills['fireball']! < 1) {
      skills['fireball'] = 1;
    }
    equippedPower ??= 'fireball';
    _initDailyQuests();
  }

  /// Save state to shared preferences
  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode({
      'coins': coins,
      'highScore': highScore,
      'totalKills': totalKills,
      'unlockedSkins': unlockedSkins,
      'selectedSkin': selectedSkin,
      'skills': skills,
      'equippedPower': equippedPower,
      'quests': quests.map((q) => q.toMap()).toList(),
      'questDay': questDay,
      'permanentRelics': permanentRelics,
      'prestige': prestige.toMap(),
      'bestCombo': bestCombo,
      'bestWave': bestWave,
      'totalRelicsFound': totalRelicsFound,
    });
    await prefs.setString('dragonState', data);
  }

  int getSkillLevel(String id) => skills[id] ?? 0;

  Skill? getSkillDef(String id) {
    for (final branch in skillTree) {
      for (final skill in branch.skills) {
        if (skill.id == id) return skill;
      }
    }
    return null;
  }

  bool canUpgradeSkill(String id) {
    final def = getSkillDef(id);
    if (def == null) return false;
    final lvl = getSkillLevel(id);
    if (lvl >= def.maxLevel) return false;
    if (def.requires != null && getSkillLevel(def.requires!) < 1) return false;
    return coins >= def.costs[lvl];
  }

  void upgradeSkill(String id) {
    if (!canUpgradeSkill(id)) return;
    final def = getSkillDef(id)!;
    final lvl = getSkillLevel(id);
    coins -= def.costs[lvl];
    skills[id] = lvl + 1;
    if (def.equipGroup != null && equippedPower == null) {
      equippedPower = id;
    }
    save();
    notifyListeners();
  }

  void equipPower(String id) {
    if (getSkillLevel(id) < 1) return;
    equippedPower = id;
    save();
    notifyListeners();
  }

  void buyOrEquipSkin(String skinId) {
    if (unlockedSkins.contains(skinId)) {
      selectedSkin = skinId;
    } else {
      final skin = allSkinsCostMap[skinId] ?? 0;
      if (coins < skin) return;
      coins -= skin;
      unlockedSkins.add(skinId);
      selectedSkin = skinId;
    }
    save();
    notifyListeners();
  }

  void addCoins(int amount) {
    coins += amount;
    save();
    notifyListeners();
  }

  void updateHighScore(int score) {
    if (score > highScore) {
      highScore = score;
      save();
      notifyListeners();
    }
  }

  // ── Quests ──
  void _initDailyQuests() {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (questDay != today) {
      final rng = Random();
      final shuffled = List<QuestTemplate>.from(questTemplates)..shuffle(rng);
      quests = shuffled.take(3).map((q) => QuestProgress(id: q.id)).toList();
      questDay = today;
      save();
    }
  }

  void updateQuestProgress(String questId, int amount) {
    final q = quests.where((x) => x.id == questId).firstOrNull;
    if (q == null || q.completed) return;
    final tpl = questTemplates.where((t) => t.id == questId).firstOrNull;
    if (tpl == null) return;
    q.progress = min(q.progress + amount, tpl.target);
    if (q.progress >= tpl.target) q.completed = true;
    save();
    notifyListeners();
  }

  void claimQuest(String questId) {
    final q = quests.where((x) => x.id == questId).firstOrNull;
    if (q == null || !q.completed || q.claimed) return;
    final tpl = questTemplates.where((t) => t.id == questId).firstOrNull;
    if (tpl == null) return;
    q.claimed = true;
    coins += tpl.reward;
    save();
    notifyListeners();
  }

  // ── Prestige / Rebirth ──
  bool canPrestige() {
    // Need at least 1000 total kills, or high score >= 500
    return totalKills >= 100 || highScore >= 500;
  }

  void performPrestige() {
    if (!canPrestige()) return;
    prestige = prestige.rebirth();
    // Reset skills but keep fireball
    skills = {'fireball': 1};
    equippedPower = 'fireball';
    // Keep skins and coins, reset kills
    totalKills = 0;
    highScore = 0;
    save();
    notifyListeners();
  }

  // ── Relics ──
  void addPermanentRelic(String relicId) {
    if (permanentRelics.length >= 3) return; // max 3 permanent relics
    permanentRelics.add(relicId);
    totalRelicsFound++;
    save();
    notifyListeners();
  }

  void removePermanentRelic(int index) {
    if (index < 0 || index >= permanentRelics.length) return;
    permanentRelics.removeAt(index);
    save();
    notifyListeners();
  }

  void updateBestCombo(int combo) {
    if (combo > bestCombo) {
      bestCombo = combo;
      save();
    }
  }

  void updateBestWave(int wave) {
    if (wave > bestWave) {
      bestWave = wave;
      save();
    }
  }
}

/// Map for skin costs
Map<String, int> get allSkinsCostMap {
  return {
    'default': 0,
    'fire': 25,
    'ice': 40,
    'shadow': 60,
    'golden': 100,
  };
}

/// Quest progress tracking
class QuestProgress {
  final String id;
  int progress;
  bool completed;
  bool claimed;

  QuestProgress({
    required this.id,
    this.progress = 0,
    this.completed = false,
    this.claimed = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'progress': progress,
        'completed': completed,
        'claimed': claimed,
      };

  factory QuestProgress.fromMap(Map<String, dynamic> map) => QuestProgress(
        id: map['id'],
        progress: map['progress'] ?? 0,
        completed: map['completed'] ?? false,
        claimed: map['claimed'] ?? false,
      );
}
