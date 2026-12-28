import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/models/player.dart';

/// Penyimpanan lokal berbasis `shared_preferences` untuk daftar pemain & preferensi.
class LocalStorage {
  LocalStorage._();

  static const String _playersKey = 'passplay_players_v1';
  static const String _discussionMinutesKey = 'passplay_discussion_minutes_v1';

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
}
