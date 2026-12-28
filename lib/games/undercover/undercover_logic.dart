import 'dart:math';
import '../../core/models/player.dart';
import '../../core/models/undercover_word.dart';

enum UndercoverRole {
  civilian,
  undercover,
  mrWhite,
}

extension UndercoverRoleX on UndercoverRole {
  String get label {
    switch (this) {
      case UndercoverRole.civilian:
        return 'WARGA';
      case UndercoverRole.undercover:
        return 'UNDERCOVER';
      case UndercoverRole.mrWhite:
        return 'MR. WHITE';
    }
  }
}

enum UndercoverWinner {
  civilian,
  undercover,
  mrWhite,
}

class UndercoverPlayerState {
  UndercoverPlayerState({
    required this.player,
    required this.role,
    required this.word,
    this.isEliminated = false,
  });

  final Player player;
  final UndercoverRole role;

  /// Kosong (`null`) khusus untuk Mr. White.
  final String? word;
  bool isEliminated;
}

class UndercoverRoundSetup {
  const UndercoverRoundSetup({
    required this.wordPair,
    required this.playerStates,
    required this.speakingOrder,
    required this.civilianWord,
    required this.undercoverWord,
  });

  final UndercoverWord wordPair;
  final List<UndercoverPlayerState> playerStates;
  final List<Player> speakingOrder;
  final String civilianWord;
  final String undercoverWord;
}

class UndercoverLogic {
  UndercoverLogic._();

  static int recommendedUndercoverCount(int totalPlayers) {
    if (totalPlayers <= 5) return 1;
    if (totalPlayers <= 8) return 2;
    return 3;
  }

  static int recommendedMrWhiteCount(int totalPlayers) {
    return totalPlayers >= 5 ? 1 : 0;
  }

  static bool isValidComposition({
    required int totalPlayers,
    required int undercoverCount,
    required int mrWhiteCount,
  }) {
    if (totalPlayers < 3) return false;
    final totalImpostors = undercoverCount + mrWhiteCount;
    if (totalImpostors < 1) return false;
    final civilians = totalPlayers - totalImpostors;
    return civilians > totalImpostors && civilians >= 2;
  }

  /// Membuat ronde baru dengan peran acak, pasangan kata acak (opsi tukar sisi),
  /// dan urutan bicara acak (Mr. White tidak pernah ditaruh pertama jika memungkinkan).
  /// Jika `excludeWordIds` diberikan, kata yang sudah dipakai dihindari sampai habis.
  static UndercoverRoundSetup createRound({
    required List<Player> players,
    required List<UndercoverWord> wordBank,
    required int undercoverCount,
    required int mrWhiteCount,
    Set<String>? excludeWordIds,
    Random? random,
  }) {
    if (!isValidComposition(
      totalPlayers: players.length,
      undercoverCount: undercoverCount,
      mrWhiteCount: mrWhiteCount,
    )) {
      throw ArgumentError('Komposisi peran Undercover tidak valid.');
    }
    if (wordBank.isEmpty) {
      throw ArgumentError('Bank kata Undercover kosong.');
    }

    final rng = random ?? Random();
    final available = (excludeWordIds != null && excludeWordIds.isNotEmpty)
        ? wordBank.where((w) => !excludeWordIds.contains(w.id)).toList()
        : wordBank;
    final pool = available.isNotEmpty ? available : wordBank;
    final pair = pool[rng.nextInt(pool.length)];
    final swapWords = rng.nextBool();
    final civilianWord = swapWords ? pair.undercover : pair.civilian;
    final undercoverWord = swapWords ? pair.civilian : pair.undercover;

    final roles = <UndercoverRole>[
      ...List.filled(undercoverCount, UndercoverRole.undercover),
      ...List.filled(mrWhiteCount, UndercoverRole.mrWhite),
      ...List.filled(
        players.length - undercoverCount - mrWhiteCount,
        UndercoverRole.civilian,
      ),
    ]..shuffle(rng);

    final playerStates = <UndercoverPlayerState>[];
    for (var i = 0; i < players.length; i++) {
      final role = roles[i];
      final word = switch (role) {
        UndercoverRole.civilian => civilianWord,
        UndercoverRole.undercover => undercoverWord,
        UndercoverRole.mrWhite => null,
      };
      playerStates.add(
        UndercoverPlayerState(
          player: players[i],
          role: role,
          word: word,
        ),
      );
    }

    final speakingOrder = buildSpeakingOrder(playerStates, random: rng);

    return UndercoverRoundSetup(
      wordPair: pair,
      playerStates: playerStates,
      speakingOrder: speakingOrder,
      civilianWord: civilianWord,
      undercoverWord: undercoverWord,
    );
  }

  /// Acak urutan bicara pemain yang masih aktif.
  /// Jika memungkinkan, hindari Mr. White sebagai pembicara pertama.
  static List<Player> buildSpeakingOrder(
    List<UndercoverPlayerState> states, {
    Random? random,
  }) {
    final rng = random ?? Random();
    final active = states.where((s) => !s.isEliminated).toList()..shuffle(rng);
    if (active.length > 1 && active.first.role == UndercoverRole.mrWhite) {
      final nonWhiteIndex =
          active.indexWhere((s) => s.role != UndercoverRole.mrWhite);
      if (nonWhiteIndex != -1) {
        final temp = active[0];
        active[0] = active[nonWhiteIndex];
        active[nonWhiteIndex] = temp;
      }
    }
    return active.map((s) => s.player).toList();
  }

  /// Mengecek kondisi menang setelah eliminasi.
  /// Mengembalikan `null` jika permainan masih harus berlanjut.
  static UndercoverWinner? checkWinner(List<UndercoverPlayerState> states) {
    final active = states.where((s) => !s.isEliminated).toList();
    final aliveCivilians =
        active.where((s) => s.role == UndercoverRole.civilian).length;
    final aliveUndercover =
        active.where((s) => s.role == UndercoverRole.undercover).length;
    final aliveMrWhite =
        active.where((s) => s.role == UndercoverRole.mrWhite).length;
    final aliveImpostors = aliveUndercover + aliveMrWhite;

    // Semua penyusup sudah tereliminasi -> Warga menang.
    if (aliveImpostors == 0) {
      return UndercoverWinner.civilian;
    }

    // Jika jumlah warga tinggal <= jumlah penyusup (atau tersisa <= 2 pemain dengan penyusup masih hidup).
    if (aliveCivilians <= aliveImpostors) {
      if (aliveUndercover > 0) {
        return UndercoverWinner.undercover;
      }
      return UndercoverWinner.mrWhite;
    }

    return null;
  }

  /// Cek apakah tebakan kata Mr. White cocok dengan kata Warga.
  static bool isMrWhiteGuessCorrect(String guess, String civilianWord) {
    String normalize(String input) => input
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ');
    return normalize(guess) == normalize(civilianWord);
  }

  /// Menghitung tambahan skor per pemain saat ronde Undercover berakhir.
  /// Warga menang: +1, Undercover menang: +2, Mr. White menang: +3.
  static Map<String, int> calculateScoreDelta(
    UndercoverRoundSetup round,
    UndercoverWinner winner,
  ) {
    final delta = <String, int>{};
    for (final state in round.playerStates) {
      switch (winner) {
        case UndercoverWinner.civilian:
          if (state.role == UndercoverRole.civilian) {
            delta[state.player.id] = 1;
          }
          break;
        case UndercoverWinner.undercover:
          if (state.role == UndercoverRole.undercover) {
            delta[state.player.id] = 2;
          }
          break;
        case UndercoverWinner.mrWhite:
          if (state.role == UndercoverRole.mrWhite) {
            delta[state.player.id] = 3;
          }
          break;
      }
    }
    return delta;
  }
}
