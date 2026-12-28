/// Data lokasi beserta daftar peran untuk permainan Spyfall.
class SpyfallLocation {
  const SpyfallLocation({
    required this.id,
    required this.name,
    required this.roles,
  });

  final String id;
  final String name;
  final List<String> roles;

  factory SpyfallLocation.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim() ?? '';
    final name = json['name']?.toString().trim() ?? '';
    final rawRoles = json['roles'];

    if (id.isEmpty || name.isEmpty || rawRoles is! List || rawRoles.isEmpty) {
      throw const FormatException(
        'Format SpyfallLocation tidak valid: id, name, atau roles kosong.',
      );
    }

    final roles = rawRoles
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (roles.isEmpty) {
      throw const FormatException(
        'Format SpyfallLocation tidak valid: daftar roles kosong.',
      );
    }

    return SpyfallLocation(
      id: id,
      name: name,
      roles: roles,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'roles': roles,
      };
}
