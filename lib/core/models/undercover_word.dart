/// Pasangan kata untuk permainan Undercover.
class UndercoverWord {
  const UndercoverWord({
    required this.id,
    required this.category,
    required this.civilian,
    required this.undercover,
  });

  final String id;
  final String category;
  final String civilian;
  final String undercover;

  factory UndercoverWord.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim() ?? '';
    final category = json['category']?.toString().trim() ?? 'Umum';
    final civilian = json['civilian']?.toString().trim() ?? '';
    final undercover = json['undercover']?.toString().trim() ?? '';

    if (id.isEmpty || civilian.isEmpty || undercover.isEmpty) {
      throw const FormatException(
        'Format UndercoverWord tidak valid: field wajib kosong.',
      );
    }

    return UndercoverWord(
      id: id,
      category: category,
      civilian: civilian,
      undercover: undercover,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'civilian': civilian,
        'undercover': undercover,
      };
}
