import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:passplay/core/models/custom_word_pack.dart';
import 'package:passplay/core/models/game_catalog_item.dart';
import 'package:passplay/core/models/game_pack_models.dart';
import 'package:passplay/core/models/player.dart';
import 'package:passplay/core/models/player_group.dart';
import 'package:passplay/core/models/spyfall_location.dart';
import 'package:passplay/core/models/undercover_word.dart';
import 'package:passplay/data/json_loader.dart';
import 'package:passplay/data/local_storage.dart';
import 'package:passplay/games/just_one/just_one_screen.dart';
import 'package:passplay/games/spyfall/spyfall_logic.dart';
import 'package:passplay/games/undercover/undercover_logic.dart';
import 'package:passplay/games/wavelength/wavelength_screen.dart';
import 'package:passplay/games/werewolf/werewolf_logic.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('JsonLoader assets (all 8 offline files)', () {
    test('loads Undercover words asset (35 pairs)', () async {
      final words = await JsonLoader.loadUndercoverWords();
      expect(words.length, greaterThanOrEqualTo(35));
    });

    test('loads Spyfall locations asset (20 locations)', () async {
      final locations = await JsonLoader.loadSpyfallLocations();
      expect(locations.length, greaterThanOrEqualTo(20));
    });

    test('loads Chameleon grids asset', () async {
      final grids = await JsonLoader.loadChameleonGrids();
      expect(grids.length, greaterThanOrEqualTo(6));
      for (final g in grids) {
        expect(g.words.length, 16);
      }
      expect(ChameleonGrid.coordinateFor(0), 'A1');
      expect(ChameleonGrid.coordinateFor(5), 'B2');
      expect(ChameleonGrid.coordinateFor(15), 'D4');
    });

    test('loads Who Am I, Just One, Wavelength, Fake Artist, Heads Up assets',
        () async {
      expect((await JsonLoader.loadCharacters()).length, greaterThanOrEqualTo(20));
      expect((await JsonLoader.loadJustOneWords()).length, greaterThanOrEqualTo(20));
      expect((await JsonLoader.loadWavelengthSpectrums()).length, greaterThanOrEqualTo(15));
      expect((await JsonLoader.loadFakeArtistWords()).length, greaterThanOrEqualTo(20));
      final decks = await JsonLoader.loadHeadsUpDecks();
      expect(decks.length, greaterThanOrEqualTo(4));
      for (final d in decks) {
        expect(d.items.length, greaterThanOrEqualTo(10));
      }
    });
  });

  group('CustomWordPack model', () {
    test('round-trips JSON serialization', () {
      const pack = CustomWordPack(
        id: 'pack_1',
        name: 'Tongkrongan',
        words: [
          UndercoverWord(
            id: 'cw_1',
            category: 'Tongkrongan',
            civilian: 'Kopi Susu',
            undercover: 'Es Teh Manis',
          ),
        ],
      );
      final restored = CustomWordPack.fromJson(pack.toJson());
      expect(restored.id, 'pack_1');
      expect(restored.words.first.civilian, 'Kopi Susu');
    });
  });

  group('UndercoverLogic', () {
    final players =
        List.generate(6, (i) => Player(id: 'p$i', name: 'Pemain ${i + 1}'));
    const wordBank = [
      UndercoverWord(id: 'uc_1', category: 'A', civilian: 'Kopi', undercover: 'Teh'),
      UndercoverWord(id: 'uc_2', category: 'B', civilian: 'Bakso', undercover: 'Mie Ayam'),
    ];

    test('avoids already-used word IDs and checks win conditions', () {
      final round = UndercoverLogic.createRound(
        players: players,
        wordBank: wordBank,
        undercoverCount: 1,
        mrWhiteCount: 1,
        excludeWordIds: {'uc_1'},
        random: Random(7),
      );
      expect(round.wordPair.id, 'uc_2');
      expect(UndercoverLogic.checkWinner(round.playerStates), isNull);

      for (final s in round.playerStates) {
        if (s.role != UndercoverRole.civilian) s.isEliminated = true;
      }
      expect(
        UndercoverLogic.checkWinner(round.playerStates),
        UndercoverWinner.civilian,
      );
    });
  });

  group('SpyfallLogic', () {
    test('avoids already-used locations and computes score deltas', () {
      final players =
          List.generate(5, (i) => Player(id: 's$i', name: 'Player ${i + 1}'));
      const locations = [
        SpyfallLocation(id: 'sf_1', name: 'Warkop', roles: ['A', 'B', 'C', 'D']),
        SpyfallLocation(id: 'sf_2', name: 'Mall', roles: ['A', 'B', 'C', 'D']),
      ];
      final round = SpyfallLogic.createRound(
        players: players,
        locations: locations,
        excludeLocationIds: {'sf_1'},
        random: Random(99),
      );
      expect(round.location.id, 'sf_2');
      expect(
        SpyfallLogic.calculateScoreDelta(round, SpyfallWinner.spy)[round.spyPlayer.id],
        2,
      );
    });
  });

  group('Just One & Wavelength helpers', () {
    test('filters duplicate clues case-insensitively', () {
      final filtered = filterDuplicateClues(['Panas', 'panas', 'Merah', 'Api', ' API ']);
      expect(filtered, equals(['Merah']));
    });

    test('calculates Wavelength distance scores', () {
      expect(calculateWavelengthScore(50, 52), 4);
      expect(calculateWavelengthScore(50, 60), 3);
      expect(calculateWavelengthScore(50, 68), 2);
      expect(calculateWavelengthScore(50, 80), 0);
    });
  });

  group('WerewolfLogic', () {
    test('assigns roles, handles Doctor protection, and checks win condition', () {
      final players =
          List.generate(6, (i) => Player(id: 'w$i', name: 'Warga ${i + 1}'));
      final states = WerewolfLogic.assignRoles(players, random: Random(12));

      final wolf = states.firstWhere((s) => s.role == WerewolfRole.werewolf);
      final doc = states.firstWhere((s) => s.role == WerewolfRole.doctor);
      final target = states.firstWhere((s) => s.role == WerewolfRole.villager);

      expect(WerewolfLogic.checkWinner(states), isNull);

      // Saved by doctor
      final saved = WerewolfLogic.resolveNightKill(
        wolfTarget: target,
        doctorTarget: target,
      );
      expect(saved, isNull);
      expect(target.isAlive, isTrue);

      // Not saved
      final killed = WerewolfLogic.resolveNightKill(
        wolfTarget: target,
        doctorTarget: doc,
      );
      expect(killed, equals(target));
      expect(target.isAlive, isFalse);

      // Eliminate wolf -> villagers win
      wolf.isAlive = false;
      expect(WerewolfLogic.checkWinner(states), WerewolfWinner.villagers);
    });
  });

  group('PlayerGroup, GameCatalogItem & LocalStorage groups', () {
    test('PlayerGroup round-trips JSON serialization', () {
      final now = DateTime.utc(2026, 12, 28, 12, 0);
      final group = PlayerGroup(
        id: 'grp_1',
        groupName: 'Anak Kos',
        players: const [
          Player(id: 'p1', name: 'Budi'),
          Player(id: 'p2', name: 'Sari'),
        ],
        lastUsed: now,
      );
      final restored = PlayerGroup.fromJson(group.toJson());
      expect(restored.id, 'grp_1');
      expect(restored.groupName, 'Anak Kos');
      expect(restored.players.length, 2);
      expect(restored.players.first.name, 'Budi');
      expect(restored.lastUsed.toUtc(), now);
    });

    test('GameCatalogItem catalog starts with Undercover and Spyfall', () {
      final sorted = GameCatalogItem.sortedCatalog;
      expect(sorted.length, 9);
      expect(sorted[0].id, 'undercover');
      expect(sorted[1].id, 'spyfall');
      expect(sorted[0].sortOrder, lessThan(sorted[1].sortOrder));
    });

    test('LocalStorage saves, sorts, touches, deletes groups and recent names',
        () async {
      SharedPreferences.setMockInitialValues({});

      final older = PlayerGroup(
        id: 'g1',
        groupName: 'Kantor',
        players: const [Player(id: 'p1', name: 'Andi')],
        lastUsed: DateTime.utc(2026, 1, 1),
      );
      final newer = PlayerGroup(
        id: 'g2',
        groupName: 'Tongkrongan',
        players: const [
          Player(id: 'p2', name: 'Budi'),
          Player(id: 'p3', name: 'Citra'),
        ],
        lastUsed: DateTime.utc(2026, 6, 1),
      );

      await LocalStorage.upsertPlayerGroup(older);
      await LocalStorage.upsertPlayerGroup(newer);

      var loaded = await LocalStorage.loadPlayerGroups();
      expect(loaded.map((g) => g.groupName).toList(), ['Tongkrongan', 'Kantor']);

      // Touching older moves it to the front
      await LocalStorage.touchPlayerGroup('g1');
      loaded = await LocalStorage.loadPlayerGroups();
      expect(loaded.first.id, 'g1');

      // Deleting removes it cleanly
      await LocalStorage.deletePlayerGroup('g2');
      loaded = await LocalStorage.loadPlayerGroups();
      expect(loaded.length, 1);
      expect(loaded.first.groupName, 'Kantor');

      // Recent names deduplicate case-insensitively and keep newest first
      await LocalStorage.recordRecentPlayerNames(['Andi', 'Budi']);
      await LocalStorage.recordRecentPlayerNames(['budi', 'Citra']);
      final recent = await LocalStorage.loadRecentPlayerNames();
      expect(recent, ['budi', 'Citra', 'Andi']);
    });
  });
}
