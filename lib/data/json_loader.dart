import 'dart:convert';
import 'package:flutter/services.dart';
import '../core/models/spyfall_location.dart';
import '../core/models/undercover_word.dart';

/// Error khusus saat memuat atau mem-parsing aset JSON game.
class AssetLoadException implements Exception {
  const AssetLoadException(this.message);
  final String message;

  @override
  String toString() => 'AssetLoadException: $message';
}

/// Loader aset JSON offline dari `assets/games/`.
class JsonLoader {
  JsonLoader._();

  static const String undercoverAssetPath =
      'assets/games/undercover_words.json';
  static const String spyfallAssetPath =
      'assets/games/spyfall_locations.json';

  static Future<List<UndercoverWord>> loadUndercoverWords({
    AssetBundle? bundle,
  }) async {
    try {
      final raw =
          await (bundle ?? rootBundle).loadString(undercoverAssetPath);
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const AssetLoadException(
          'Format JSON Undercover harus berupa array.',
        );
      }
      final words = <UndercoverWord>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          words.add(UndercoverWord.fromJson(item));
        } else if (item is Map) {
          words.add(
            UndercoverWord.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
      if (words.isEmpty) {
        throw const AssetLoadException('Daftar kata Undercover kosong.');
      }
      return words;
    } on AssetLoadException {
      rethrow;
    } on FormatException catch (e) {
      throw AssetLoadException('JSON Undercover tidak valid: ${e.message}');
    } catch (e) {
      throw AssetLoadException('Gagal memuat kata Undercover: $e');
    }
  }

  static Future<List<SpyfallLocation>> loadSpyfallLocations({
    AssetBundle? bundle,
  }) async {
    try {
      final raw = await (bundle ?? rootBundle).loadString(spyfallAssetPath);
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const AssetLoadException(
          'Format JSON Spyfall harus berupa array.',
        );
      }
      final locations = <SpyfallLocation>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          locations.add(SpyfallLocation.fromJson(item));
        } else if (item is Map) {
          locations.add(
            SpyfallLocation.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
      if (locations.isEmpty) {
        throw const AssetLoadException('Daftar lokasi Spyfall kosong.');
      }
      return locations;
    } on AssetLoadException {
      rethrow;
    } on FormatException catch (e) {
      throw AssetLoadException('JSON Spyfall tidak valid: ${e.message}');
    } catch (e) {
      throw AssetLoadException('Gagal memuat lokasi Spyfall: $e');
    }
  }
}
