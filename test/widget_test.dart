import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:passplay/core/models/player.dart';
import 'package:passplay/core/models/spyfall_location.dart';
import 'package:passplay/core/models/undercover_word.dart';
import 'package:passplay/data/json_loader.dart';
import 'package:passplay/games/spyfall/spyfall_logic.dart';
import 'package:passplay/games/undercover/undercover_logic.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('JsonLoader assets', () {
    test('loads valid Undercover words asset', () async {
      final words = await JsonLoader.loadUndercoverWords();
      expect(words.length, greaterThanOrEqualTo(15));
      for (final w in words) {
        expect(w.civilian, isNotEmpty);
        expect(w.undercover, isNotEmpty);
        expect(w.civilian, isNot(equals(w.undercover)));
      }
    });

    test('loads valid Spyfall locations asset', () async {
      final locations = await JsonLoader.loadSpyfallLocations();
      expect(locations.length, greaterThanOrEqualTo(10));
      for (final loc in locations) {
        expect(loc.name, isNotEmpty);
        expect(loc.roles.length, greaterThanOrEqualTo(4));
      }
    });
  });

  group('UndercoverLogic', () {
    final players = List.generate(
      6,
      (i) => Player(id: 'p$i', name: 'Pemain ${i + 1}'),
    );
    const wordBank = [
      UndercoverWord(
        id: 'uc_test',
        category: 'Minuman',
        civilian: 'Kopi',
        undercover: 'Teh',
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

    test('checks win conditions and Mr. White guess', () {
      final round = UndercoverLogic.createRound(
        players: players,
        wordBank: wordBank,
        undercoverCount: 1,
        mrWhiteCount: 0,
        random: Random(7),
      );

      expect(UndercoverLogic.checkWinner(round.playerStates), isNull);

      for (final s in round.playerStates) {
        if (s.role == UndercoverRole.undercover) {
          s.isEliminated = true;
        }
      }
      expect(
        UndercoverLogic.checkWinner(round.playerStates),
        UndercoverWinner.civilian,
      );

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
    test('assigns exactly 1 spy and valid roles for locals', () {
      final players = List.generate(
        5,
        (i) => Player(id: 's$i', name: 'Player ${i + 1}'),
      );
      const locations = [
        SpyfallLocation(
          id: 'sf_test',
          name: 'Warkop',
          roles: ['Pemilik', 'Pelanggan', 'Tukang Parkir', 'Kurir'],
        ),
      ];

      final round = SpyfallLogic.createRound(
        players: players,
        locations: locations,
        random: Random(99),
      );

      final spies = round.assignments.where((a) => a.isSpy).toList();
      final locals = round.assignments.where((a) => !a.isSpy).toList();

      expect(spies.length, 1);
      expect(spies.first.locationName, isNull);
      expect(spies.first.roleName, isNull);
      expect(locals.length, 4);
      for (final local in locals) {
        expect(local.locationName, equals('Warkop'));
        expect(local.roleName, isNotNull);
      }
    });
  });
}
