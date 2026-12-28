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
    Random? random,
  }) {
    if (players.length < 3) {
      throw ArgumentError('Minimal 3 pemain dibutuhkan untuk Spyfall.');
    }
    if (locations.isEmpty) {
      throw ArgumentError('Daftar lokasi Spyfall kosong.');
    }

    final rng = random ?? Random();
    final location = locations[rng.nextInt(locations.length)];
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
}
