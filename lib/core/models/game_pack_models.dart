/// Grid 4x4 (16 kata) untuk game Chameleon.
class ChameleonGrid {
  const ChameleonGrid({
    required this.id,
    required this.topic,
    required this.words,
  });

  final String id;
  final String topic;
  final List<String> words;

  factory ChameleonGrid.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim() ?? '';
    final topic = json['topic']?.toString().trim() ?? '';
    final rawWords = json['words'];
    if (id.isEmpty || topic.isEmpty || rawWords is! List || rawWords.length != 16) {
      throw const FormatException(
        'ChameleonGrid tidak valid: wajib berisi id, topic, dan 16 words.',
      );
    }
    return ChameleonGrid(
      id: id,
      topic: topic,
      words: rawWords.map((e) => e.toString().trim()).toList(),
    );
  }

  /// Mengubah indeks 0..15 menjadi koordinat grid `A1`..`D4`.
  static String coordinateFor(int index) {
    const rows = ['A', 'B', 'C', 'D'];
    final row = rows[index ~/ 4];
    final col = (index % 4) + 1;
    return '$row$col';
  }
}

/// Pasangan kutub berlawanan untuk game Wavelength.
class WavelengthSpectrum {
  const WavelengthSpectrum({
    required this.id,
    required this.left,
    required this.right,
  });

  final String id;
  final String left;
  final String right;

  factory WavelengthSpectrum.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim() ?? '';
    final left = json['left']?.toString().trim() ?? '';
    final right = json['right']?.toString().trim() ?? '';
    if (id.isEmpty || left.isEmpty || right.isEmpty) {
      throw const FormatException(
        'WavelengthSpectrum tidak valid: id/left/right kosong.',
      );
    }
    return WavelengthSpectrum(id: id, left: left, right: right);
  }
}

/// Deck kategori kartu untuk game Heads Up! / Tebak Gaya.
class HeadsUpDeck {
  const HeadsUpDeck({
    required this.id,
    required this.title,
    required this.items,
  });

  final String id;
  final String title;
  final List<String> items;

  factory HeadsUpDeck.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim() ?? '';
    final title = json['title']?.toString().trim() ?? '';
    final rawItems = json['items'];
    if (id.isEmpty || title.isEmpty || rawItems is! List || rawItems.isEmpty) {
      throw const FormatException(
        'HeadsUpDeck tidak valid: id/title/items kosong.',
      );
    }
    return HeadsUpDeck(
      id: id,
      title: title,
      items: rawItems.map((e) => e.toString().trim()).toList(),
    );
  }
}
