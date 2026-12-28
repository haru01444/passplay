import 'dart:convert';
import 'package:flutter/services.dart';
import '../core/models/game_pack_models.dart';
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

  static const String undercoverAssetPath = 'assets/games/undercover_words.json';
  static const String spyfallAssetPath = 'assets/games/spyfall_locations.json';
  static const String chameleonAssetPath = 'assets/games/chameleon_grids.json';
  static const String charactersAssetPath = 'assets/games/characters.json';
  static const String justOneAssetPath = 'assets/games/just_one_words.json';
  static const String wavelengthAssetPath = 'assets/games/wavelength_spectrums.json';
  static const String fakeArtistAssetPath = 'assets/games/fake_artist_words.json';
  static const String headsUpAssetPath = 'assets/games/heads_up_decks.json';

  static Future<List<T>> _loadList<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson,
    String label, {
    AssetBundle? bundle,
  }) async {
    try {
      final raw = await (bundle ?? rootBundle).loadString(path);
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw AssetLoadException('Format JSON $label harus berupa array.');
      }
      final items = <T>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          items.add(fromJson(item));
        } else if (item is Map) {
          items.add(fromJson(Map<String, dynamic>.from(item)));
        }
      }
      if (items.isEmpty) {
        throw AssetLoadException('Daftar $label kosong.');
      }
      return items;
    } on AssetLoadException {
      rethrow;
    } on FormatException catch (e) {
      throw AssetLoadException('JSON $label tidak valid: ${e.message}');
    } catch (e) {
      throw AssetLoadException('Gagal memuat $label: $e');
    }
  }

  static Future<List<String>> _loadStringList(
    String path,
    String label, {
    AssetBundle? bundle,
  }) async {
    try {
      final raw = await (bundle ?? rootBundle).loadString(path);
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw AssetLoadException('Format JSON $label harus berupa array.');
      }
      final items = decoded
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (items.isEmpty) {
        throw AssetLoadException('Daftar $label kosong.');
      }
      return items;
    } on AssetLoadException {
      rethrow;
    } on FormatException catch (e) {
      throw AssetLoadException('JSON $label tidak valid: ${e.message}');
    } catch (e) {
      throw AssetLoadException('Gagal memuat $label: $e');
    }
  }

  static Future<List<UndercoverWord>> loadUndercoverWords({
    AssetBundle? bundle,
  }) =>
      _loadList(
        undercoverAssetPath,
        UndercoverWord.fromJson,
        'kata Undercover',
        bundle: bundle,
      );

  static Future<List<SpyfallLocation>> loadSpyfallLocations({
    AssetBundle? bundle,
  }) =>
      _loadList(
        spyfallAssetPath,
        SpyfallLocation.fromJson,
        'lokasi Spyfall',
        bundle: bundle,
      );

  static Future<List<ChameleonGrid>> loadChameleonGrids({
    AssetBundle? bundle,
  }) =>
      _loadList(
        chameleonAssetPath,
        ChameleonGrid.fromJson,
        'grid Chameleon',
        bundle: bundle,
      );

  static Future<List<String>> loadCharacters({AssetBundle? bundle}) =>
      _loadStringList(charactersAssetPath, 'karakter Who Am I', bundle: bundle);

  static Future<List<String>> loadJustOneWords({AssetBundle? bundle}) =>
      _loadStringList(justOneAssetPath, 'kata Just One', bundle: bundle);

  static Future<List<WavelengthSpectrum>> loadWavelengthSpectrums({
    AssetBundle? bundle,
  }) =>
      _loadList(
        wavelengthAssetPath,
        WavelengthSpectrum.fromJson,
        'spektrum Wavelength',
        bundle: bundle,
      );

  static Future<List<String>> loadFakeArtistWords({AssetBundle? bundle}) =>
      _loadStringList(
        fakeArtistAssetPath,
        'kata Fake Artist',
        bundle: bundle,
      );

  static Future<List<HeadsUpDeck>> loadHeadsUpDecks({AssetBundle? bundle}) =>
      _loadList(
        headsUpAssetPath,
        HeadsUpDeck.fromJson,
        'deck Heads Up!',
        bundle: bundle,
      );
}
