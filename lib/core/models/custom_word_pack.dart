import 'undercover_word.dart';

/// Paket kata kustom buatan pengguna (*inside joke* kelompok) untuk Undercover.
class CustomWordPack {
  const CustomWordPack({
    required this.id,
    required this.name,
    required this.words,
  });

  final String id;
  final String name;
  final List<UndercoverWord> words;

  CustomWordPack copyWith({
    String? id,
    String? name,
    List<UndercoverWord>? words,
  }) {
    return CustomWordPack(
      id: id ?? this.id,
      name: name ?? this.name,
      words: words ?? this.words,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'words': words.map((w) => w.toJson()).toList(),
      };

  factory CustomWordPack.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim() ?? '';
    final name = json['name']?.toString().trim() ?? '';
    final rawWords = json['words'];
    if (id.isEmpty || name.isEmpty) {
      throw const FormatException('CustomWordPack tidak valid.');
    }
    final words = <UndercoverWord>[];
    if (rawWords is List) {
      for (final item in rawWords) {
        if (item is Map<String, dynamic>) {
          words.add(UndercoverWord.fromJson(item));
        } else if (item is Map) {
          words.add(UndercoverWord.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return CustomWordPack(id: id, name: name, words: words);
  }
}
