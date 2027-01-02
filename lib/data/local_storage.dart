import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/models/custom_word_pack.dart';
import '../core/models/player.dart';
import '../core/models/player_group.dart';

/// Penyimpanan lokal berbasis `shared_preferences` untuk pemain, grup pemain,
/// riwayat nama, preferensi, riwayat kata/lokasi, paket kata kustom, dan skor sesi.
class LocalStorage {
  LocalStorage._();

  static const String _playersKey = 'passplay_players_v1';
  static const String _playerGroupsKey = 'passplay_player_groups_v1';
  static const String _recentPlayerNamesKey = 'passplay_recent_player_names_v1';
  static const String _discussionMinutesKey = 'passplay_discussion_minutes_v1';
  static const String _usedUndercoverIdsKey = 'passplay_used_uc_ids_v1';
  static const String _usedSpyfallIdsKey = 'passplay_used_sf_ids_v1';
  static const String _customPacksKey = 'passplay_custom_packs_v1';
  static const String _sessionScoresKey = 'passplay_session_scores_v1';
  static const String _homeLayoutKey = 'passplay_home_layout_v1';
  static const String _sfxEnabledKey = 'passplay_sfx_enabled_v1';
  static const String _bgmEnabledKey = 'passplay_bgm_enabled_v1';

  // --- Players ---

  static Future<List<Player>> loadPlayers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_playersKey);
      if (raw == null || raw.isEmpty) {
        return const [];
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final players = <Player>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          players.add(Player.fromJson(item));
        } else if (item is Map) {
          players.add(Player.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      return players;
    } catch (e) {
      debugPrint('Gagal memuat daftar pemain: $e');
      return const [];
    }
  }

  static Future<void> savePlayers(List<Player> players) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(players.map((p) => p.toJson()).toList());
      await prefs.setString(_playersKey, encoded);
    } catch (e) {
      debugPrint('Gagal menyimpan daftar pemain: $e');
    }
  }

  // --- Player Groups ---

  /// Memuat grup pemain tersimpan, diurutkan dari yang paling baru dipakai.
  static Future<List<PlayerGroup>> loadPlayerGroups() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_playerGroupsKey);
      if (raw == null || raw.isEmpty) {
        return const [];
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final groups = <PlayerGroup>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          groups.add(PlayerGroup.fromJson(item));
        } else if (item is Map) {
          groups.add(PlayerGroup.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      groups.sort((a, b) => b.lastUsed.compareTo(a.lastUsed));
      return groups;
    } catch (e) {
      debugPrint('Gagal memuat grup pemain: $e');
      return const [];
    }
  }

  static Future<void> savePlayerGroups(List<PlayerGroup> groups) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(groups.map((g) => g.toJson()).toList());
      await prefs.setString(_playerGroupsKey, encoded);
    } catch (e) {
      debugPrint('Gagal menyimpan grup pemain: $e');
    }
  }

  /// Menyimpan grup baru atau memperbarui grup dengan nama/id yang sama.
  static Future<List<PlayerGroup>> upsertPlayerGroup(PlayerGroup group) async {
    final current = List<PlayerGroup>.of(await loadPlayerGroups());
    final existingIndex = current.indexWhere(
      (g) =>
          g.id == group.id ||
          g.groupName.toLowerCase() == group.groupName.toLowerCase(),
    );
    if (existingIndex >= 0) {
      current[existingIndex] = group.copyWith(id: current[existingIndex].id);
    } else {
      current.add(group);
    }
    current.sort((a, b) => b.lastUsed.compareTo(a.lastUsed));
    await savePlayerGroups(current);
    return current;
  }

  static Future<List<PlayerGroup>> deletePlayerGroup(String groupId) async {
    final current = List<PlayerGroup>.of(await loadPlayerGroups());
    current.removeWhere((g) => g.id == groupId);
    await savePlayerGroups(current);
    return current;
  }

  static Future<List<PlayerGroup>> touchPlayerGroup(String groupId) async {
    final current = List<PlayerGroup>.of(await loadPlayerGroups());
    final index = current.indexWhere((g) => g.id == groupId);
    if (index >= 0) {
      current[index] = current[index].copyWith(lastUsed: DateTime.now());
      current.sort((a, b) => b.lastUsed.compareTo(a.lastUsed));
      await savePlayerGroups(current);
    }
    return current;
  }

  // --- Recent Player Names ---

  static Future<List<String>> loadRecentPlayerNames() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_recentPlayerNamesKey) ?? const [];
    } catch (e) {
      debugPrint('Gagal memuat riwayat nama pemain: $e');
      return const [];
    }
  }

  static Future<List<String>> recordRecentPlayerNames(
    List<String> names, {
    int maxItems = 30,
  }) async {
    try {
      final existing = await loadRecentPlayerNames();
      final result = <String>[];
      final seen = <String>{};

      for (final raw in [...names, ...existing]) {
        final trimmed = raw.trim();
        if (trimmed.isEmpty) continue;
        final lower = trimmed.toLowerCase();
        if (seen.add(lower)) {
          result.add(trimmed);
        }
        if (result.length >= maxItems) break;
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentPlayerNamesKey, result);
      return result;
    } catch (e) {
      debugPrint('Gagal menyimpan riwayat nama pemain: $e');
      return const [];
    }
  }

  // --- Discussion Duration ---

  static Future<int> loadDiscussionMinutes({int defaultValue = 5}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final val = prefs.getInt(_discussionMinutesKey);
      if (val == 3 || val == 5 || val == 7) {
        return val!;
      }
      return defaultValue;
    } catch (_) {
      return defaultValue;
    }
  }

  static Future<void> saveDiscussionMinutes(int minutes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_discussionMinutesKey, minutes);
    } catch (e) {
      debugPrint('Gagal menyimpan durasi diskusi: $e');
    }
  }

  // --- Used Word / Location History ---

  static Future<Set<String>> loadUsedUndercoverIds() async {
    return _loadStringSet(_usedUndercoverIdsKey);
  }

  static Future<void> saveUsedUndercoverIds(Set<String> ids) async {
    await _saveStringSet(_usedUndercoverIdsKey, ids);
  }

  static Future<Set<String>> loadUsedSpyfallIds() async {
    return _loadStringSet(_usedSpyfallIdsKey);
  }

  static Future<void> saveUsedSpyfallIds(Set<String> ids) async {
    await _saveStringSet(_usedSpyfallIdsKey, ids);
  }

  static Future<Set<String>> _loadStringSet(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(key);
      return list == null ? <String>{} : list.toSet();
    } catch (e) {
      debugPrint('Gagal memuat riwayat $key: $e');
      return <String>{};
    }
  }

  static Future<void> _saveStringSet(String key, Set<String> values) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(key, values.toList());
    } catch (e) {
      debugPrint('Gagal menyimpan riwayat $key: $e');
    }
  }

  // --- Custom Undercover Word Packs ---

  static Future<List<CustomWordPack>> loadCustomPacks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_customPacksKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final packs = <CustomWordPack>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          packs.add(CustomWordPack.fromJson(item));
        } else if (item is Map) {
          packs.add(CustomWordPack.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      return packs;
    } catch (e) {
      debugPrint('Gagal memuat paket kata kustom: $e');
      return const [];
    }
  }

  static Future<void> saveCustomPacks(List<CustomWordPack> packs) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(packs.map((p) => p.toJson()).toList());
      await prefs.setString(_customPacksKey, encoded);
    } catch (e) {
      debugPrint('Gagal menyimpan paket kata kustom: $e');
    }
  }

  // --- Session Scores ---

  static Future<Map<String, int>> loadScores() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_sessionScoresKey);
      if (raw == null || raw.isEmpty) return <String, int>{};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return <String, int>{};
      final result = <String, int>{};
      decoded.forEach((key, value) {
        if (value is num) {
          result[key.toString()] = value.toInt();
        }
      });
      return result;
    } catch (e) {
      debugPrint('Gagal memuat skor sesi: $e');
      return <String, int>{};
    }
  }

  static Future<void> saveScores(Map<String, int> scores) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionScoresKey, jsonEncode(scores));
    } catch (e) {
      debugPrint('Gagal menyimpan skor sesi: $e');
    }
  }

  static Future<void> addPoints(Map<String, int> delta) async {
    final current = await loadScores();
    delta.forEach((playerId, pts) {
      current[playerId] = (current[playerId] ?? 0) + pts;
    });
    await saveScores(current);
  }

  static Future<void> resetScores() async {
    await saveScores(<String, int>{});
  }

  // --- Home Screen Layout Preference (carousel | grid) ---

  static Future<String> loadHomeLayout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final val = prefs.getString(_homeLayoutKey);
      return (val == 'grid' || val == 'carousel') ? val! : 'carousel';
    } catch (_) {
      return 'carousel';
    }
  }

  static Future<void> saveHomeLayout(String layout) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_homeLayoutKey, layout);
    } catch (e) {
      debugPrint('Gagal menyimpan preferensi tampilan home: $e');
    }
  }

  // --- Audio Preferences (SFX & BGM) ---

  static Future<bool> loadSfxEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_sfxEnabledKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> saveSfxEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_sfxEnabledKey, enabled);
    } catch (e) {
      debugPrint('Gagal menyimpan preferensi SFX: $e');
    }
  }

  static Future<bool> loadBgmEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_bgmEnabledKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> saveBgmEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_bgmEnabledKey, enabled);
    } catch (e) {
      debugPrint('Gagal menyimpan preferensi BGM: $e');
    }
  }
}
