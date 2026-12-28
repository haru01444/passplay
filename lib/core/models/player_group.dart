import 'player.dart';

/// Grup pemain tersimpan untuk fitur Import Pemain di Lobby.
/// Sesuai entitas ERD `PLAYER_GROUP` di penyimpanan lokal JSON / `shared_preferences`.
class PlayerGroup {
  const PlayerGroup({
    required this.id,
    required this.groupName,
    required this.players,
    required this.lastUsed,
  });

  final String id;
  final String groupName;
  final List<Player> players;
  final DateTime lastUsed;

  PlayerGroup copyWith({
    String? id,
    String? groupName,
    List<Player>? players,
    DateTime? lastUsed,
  }) {
    return PlayerGroup(
      id: id ?? this.id,
      groupName: groupName ?? this.groupName,
      players: players ?? this.players,
      lastUsed: lastUsed ?? this.lastUsed,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'groupName': groupName,
        'players': players.map((p) => p.toJson()).toList(),
        'lastUsed': lastUsed.toIso8601String(),
      };

  factory PlayerGroup.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim() ?? '';
    final groupName = json['groupName']?.toString().trim() ?? '';
    if (id.isEmpty || groupName.isEmpty) {
      throw const FormatException(
        'Data grup pemain tidak valid: id/groupName kosong.',
      );
    }

    final rawPlayers = json['players'];
    final players = <Player>[];
    if (rawPlayers is List) {
      for (final item in rawPlayers) {
        if (item is Map<String, dynamic>) {
          players.add(Player.fromJson(item));
        } else if (item is Map) {
          players.add(Player.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    final rawLastUsed = json['lastUsed']?.toString();
    final lastUsed = (rawLastUsed != null && rawLastUsed.isNotEmpty)
        ? (DateTime.tryParse(rawLastUsed) ?? DateTime.fromMillisecondsSinceEpoch(0))
        : DateTime.fromMillisecondsSinceEpoch(0);

    return PlayerGroup(
      id: id,
      groupName: groupName,
      players: players,
      lastUsed: lastUsed,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayerGroup &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
