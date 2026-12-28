import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:passplay/core/models/custom_word_pack.dart';
import 'package:passplay/core/models/player.dart';
import 'package:passplay/core/models/spyfall_location.dart';
import 'package:passplay/core/models/undercover_word.dart';
import 'package:passplay/data/json_loader.dart';
import 'package:passplay/games/spyfall/spyfall_logic.dart';
import 'package:passplay/games/undercover/undercover_logic.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('JsonLoader assets', () {
    test('loads expanded Undercover words asset (35 pairs)', () async {
      final words = await JsonLoader.loadUndercoverWords();
      expect(words.length, greaterThanOrEqualTo(35));
      for (final w in words) {
        expect(w.civilian, isNotEmpty);
        expect(w.undercover, isNotEmpty);
        expect(w.civilian, isNot(equals(w.undercover)));
      }
    });

    test('loads expanded Spyfall locations asset (20 locations)', () async {
      final locations = await JsonLoader.loadSpyfallLocations();
      expect(locations.length, greaterThanOrEqualTo(20));
      for (final loc in locations) {
        expect(loc.name, isNotEmpty);
        expect(loc.roles.length, greaterThanOrEqualTo(4));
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
      expect(restored.name, 'Tongkrongan');
      expect(restored.words.length, 1);
      expect(restored.words.first.civilian, 'Kopi Susu');
    });
  });

  group('UndercoverLogic', () {
    final players = List.generate(
      6,
      (i) => Player(id: 'p$i', name: 'Pemain ${i + 1}'),
    );
    const wordBank = [
      UndercoverWord(
        id: 'uc_1',
        category: 'Minuman',
        civilian: 'Kopi',
        undercover: 'Teh',
      ),
      UndercoverWord(
        id: 'uc_2',
        category: 'Makanan',
        civilian: 'Bakso',
        undercover: 'Mie Ayam',
      ),
    ];

    test('validates compositions properly', () {
      expect(
        UndercoverLogic.isValidComposition(
          totalPlayers: 3,
          undercoverCount: 1,
          mrWhiteCount: 0,
        ),
        isTrue,
      );
      expect(
        UndercoverLogic.isValidComposition(
          totalPlayers: 3,
          undercoverCount: 1,
          mrWhiteCount: 1,
        ),
        isFalse,
      );
      expect(
        UndercoverLogic.isValidComposition(
          totalPlayers: 6,
          undercoverCount: 0,
          mrWhiteCount: 0,
        ),
        isFalse,
      );
    });

    test('avoids already-used word IDs when creating round', () {
      final round = UndercoverLogic.createRound(
        players: players,
        wordBank: wordBank,
        undercoverCount: 1,
        mrWhiteCount: 0,
        excludeWordIds: {'uc_1'},
        random: Random(1),
      );
      expect(round.wordPair.id, equals('uc_2'));
    });

    test('assigns exact roles, words, and avoids Mr. White speaking first', () {
      final round = UndercoverLogic.createRound(
        players: players,
        wordBank: wordBank,
        undercoverCount: 1,
        mrWhiteCount: 1,
        random: Random(42),
      );

      final civilians = round.playerStates
          .where((s) => s.role == UndercoverRole.civilian)
          .toList();
      final undercovers = round.playerStates
          .where((s) => s.role == UndercoverRole.undercover)
          .toList();
      final whites = round.playerStates
          .where((s) => s.role == UndercoverRole.mrWhite)
          .toList();

      expect(civilians.length, 4);
      expect(undercovers.length, 1);
      expect(whites.length, 1);
      expect(whites.first.word, isNull);
      expect(undercovers.first.word, equals(round.undercoverWord));
      expect(civilians.first.word, equals(round.civilianWord));

      final firstSpeaker = round.speakingOrder.first;
      expect(firstSpeaker.id, isNot(equals(whites.first.player.id)));
    });

    test('checks win conditions, Mr. White guess, and score deltas', () {
      final round = UndercoverLogic.createRound(
        players: players,
        wordBank: wordBank,
        undercoverCount: 1,
        mrWhiteCount: 1,
        random: Random(7),
      );

      expect(UndercoverLogic.checkWinner(round.playerStates), isNull);

      for (final s in round.playerStates) {
        if (s.role != UndercoverRole.civilian) {
          s.isEliminated = true;
        }
      }
      expect(
        UndercoverLogic.checkWinner(round.playerStates),
        UndercoverWinner.civilian,
      );

      final whiteDelta =
          UndercoverLogic.calculateScoreDelta(round, UndercoverWinner.mrWhite);
      expect(whiteDelta.values.single, equals(3));

      expect(
        UndercoverLogic.isMrWhiteGuessCorrect('  kopi  ', 'Kopi'),
        isTrue,
      );
      expect(
        UndercoverLogic.isMrWhiteGuessCorrect('Teh', 'Kopi'),
        isFalse,
      );
    });
  });

  group('SpyfallLogic', () {
    test('avoids already-used locations and computes score deltas', () {
      final players = List.generate(
        5,
        (i) => Player(id: 's$i', name: 'Player ${i + 1}'),
      );
      const locations = [
        SpyfallLocation(
          id: 'sf_1',
          name: 'Warkop',
          roles: ['Pemilik', 'Pelanggan', 'Tukang Parkir', 'Kurir'],
        ),
        SpyfallLocation(
          id: 'sf_2',
          name: 'Mall',
          roles: ['Satpam', 'Kasir', 'Barista', 'Pengunjung'],
        ),
      ];

      final round = SpyfallLogic.createRound(
        players: players,
        locations: locations,
        excludeLocationIds: {'sf_1'},
        random: Random(99),
      );

      expect(round.location.id, equals('sf_2'));
      final spies = round.assignments.where((a) => a.isSpy).toList();
      final locals = round.assignments.where((a) => !a.isSpy).toList();

      expect(spies.length, 1);
      expect(spies.first.locationName, isNull);
      expect(spies.first.roleName, isNull);
      expect(locals.length, 4);
      for (final local in locals) {
        expect(local.locationName, equals('Mall'));
        expect(local.roleName, isNotNull);
      }

      final spyDelta =
          SpyfallLogic.calculateScoreDelta(round, SpyfallWinner.spy);
      expect(spyDelta[round.spyPlayer.id], equals(2));

      final localDelta =
          SpyfallLogic.calculateScoreDelta(round, SpyfallWinner.locals);
      expect(localDelta.length, equals(4));
      expect(localDelta.values.every((v) => v == 1), isTrue);
    });
  });
}
