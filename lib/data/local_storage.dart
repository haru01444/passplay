import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/models/custom_word_pack.dart';
import '../core/models/player.dart';

/// Penyimpanan lokal berbasis `shared_preferences` untuk pemain, preferensi,
/// riwayat kata/lokasi, paket kata kustom, dan skor sesi.
class LocalStorage {
  LocalStorage._();

  static const String _playersKey = 'passplay_players_v1';
  static const String _discussionMinutesKey = 'passplay_discussion_minutes_v1';
  static const String _usedUndercoverIdsKey = 'passplay_used_uc_ids_v1';
  static const String _usedSpyfallIdsKey = 'passplay_used_sf_ids_v1';
  static const String _customPacksKey = 'passplay_custom_packs_v1';
  static const String _sessionScoresKey = 'passplay_session_scores_v1';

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
}
