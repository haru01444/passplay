import 'dart:math';
import '../../core/models/player.dart';
import '../../core/models/spyfall_location.dart';

enum SpyfallWinner {
  locals,
  spy,
}

class SpyfallPlayerAssignment {
  const SpyfallPlayerAssignment({
    required this.player,
    required this.isSpy,
    required this.locationName,
    required this.roleName,
  });

  final Player player;
  final bool isSpy;

  /// `null` jika pemain adalah Mata-mata.
  final String? locationName;

  /// `null` jika pemain adalah Mata-mata.
  final String? roleName;
}

class SpyfallRoundSetup {
  const SpyfallRoundSetup({
    required this.location,
    required this.assignments,
    required this.spyPlayer,
    required this.startingPlayer,
  });

  final SpyfallLocation location;
  final List<SpyfallPlayerAssignment> assignments;
  final Player spyPlayer;
  final Player startingPlayer;
}

class SpyfallLogic {
  SpyfallLogic._();

  static SpyfallRoundSetup createRound({
    required List<Player> players,
    required List<SpyfallLocation> locations,
    Set<String>? excludeLocationIds,
    Random? random,
  }) {
    if (players.length < 3) {
      throw ArgumentError('Minimal 3 pemain dibutuhkan untuk Spyfall.');
    }
    if (locations.isEmpty) {
      throw ArgumentError('Daftar lokasi Spyfall kosong.');
    }

    final rng = random ?? Random();
    final available =
        (excludeLocationIds != null && excludeLocationIds.isNotEmpty)
            ? locations.where((l) => !excludeLocationIds.contains(l.id)).toList()
            : locations;
    final pool = available.isNotEmpty ? available : locations;
    final location = pool[rng.nextInt(pool.length)];
    final spyIndex = rng.nextInt(players.length);
    final shuffledRoles = List<String>.from(location.roles)..shuffle(rng);

    final assignments = <SpyfallPlayerAssignment>[];
    var roleCursor = 0;
    for (var i = 0; i < players.length; i++) {
      final player = players[i];
      if (i == spyIndex) {
        assignments.add(
          SpyfallPlayerAssignment(
            player: player,
            isSpy: true,
            locationName: null,
            roleName: null,
          ),
        );
      } else {
        final role = shuffledRoles[roleCursor % shuffledRoles.length];
        roleCursor++;
        assignments.add(
          SpyfallPlayerAssignment(
            player: player,
            isSpy: false,
            locationName: location.name,
            roleName: role,
          ),
        );
      }
    }

    final startingPlayer = players[rng.nextInt(players.length)];

    return SpyfallRoundSetup(
      location: location,
      assignments: assignments,
      spyPlayer: players[spyIndex],
      startingPlayer: startingPlayer,
    );
  }

  /// Menghitung tambahan skor per pemain saat ronde Spyfall berakhir.
  /// Warga Lokal menang: +1, Mata-mata menang: +2.
  static Map<String, int> calculateScoreDelta(
    SpyfallRoundSetup round,
    SpyfallWinner winner,
  ) {
    final delta = <String, int>{};
    for (final a in round.assignments) {
      if (winner == SpyfallWinner.spy && a.isSpy) {
        delta[a.player.id] = 2;
      } else if (winner == SpyfallWinner.locals && !a.isSpy) {
        delta[a.player.id] = 1;
      }
    }
    return delta;
  }
}
