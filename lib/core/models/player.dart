/// Daftar avatar karakter low-poly PASSPLAY yang tersedia di Meja Pemain.
abstract final class PlayerAvatar {
  static const List<MapEntry<String, String>> all = [
    MapEntry('char_1', 'assets/images/games/CHARACTER/char_1.png'),
    MapEntry('char_2', 'assets/images/games/CHARACTER/char_2.png'),
    MapEntry('char_3', 'assets/images/games/CHARACTER/char_3.png'),
    MapEntry('char_4', 'assets/images/games/CHARACTER/char_4.png'),
    MapEntry('char_5', 'assets/images/games/CHARACTER/char_5.png'),
  ];

  static String assetFor(String? avatarId) {
    if (avatarId != null) {
      for (final entry in all) {
        if (entry.key == avatarId) return entry.value;
      }
    }
    return all.first.value;
  }

  static String defaultForSeed(String seed) {
    final idx = seed.hashCode.abs() % all.length;
    return all[idx].key;
  }
}

/// Model pemain yang digunakan lintas game (Undercover, Spyfall, dll).
class Player {
  const Player({
    required this.id,
    required this.name,
    this.avatarId,
  });

  final String id;
  final String name;
  final String? avatarId;

  String get resolvedAvatarAsset =>
      PlayerAvatar.assetFor(avatarId ?? PlayerAvatar.defaultForSeed(id));

  Player copyWith({
    String? id,
    String? name,
    String? avatarId,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      avatarId: avatarId ?? this.avatarId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (avatarId != null) 'avatarId': avatarId,
      };

  factory Player.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final name = json['name']?.toString().trim() ?? '';
    if (id.isEmpty || name.isEmpty) {
      throw const FormatException('Data pemain tidak valid: id/name kosong.');
    }
    final avatarId = json['avatarId']?.toString();
    return Player(
      id: id,
      name: name,
      avatarId: (avatarId != null && avatarId.isNotEmpty) ? avatarId : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Player && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
