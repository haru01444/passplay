import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Representasi katalog kartu game pada Home Screen & metadata untuk Lobby Screen.
/// Sesuai entitas ERD `GAME`.
class GameCatalogItem {
  const GameCatalogItem({
    required this.id,
    required this.title,
    required this.shortDesc,
    required this.minPlayers,
    required this.maxPlayers,
    required this.sortOrder,
    required this.assetJsonPath,
    required this.accentColor,
    required this.bgColor,
    required this.gradientTop,
    required this.gradientBottom,
    required this.icon,
    required this.phaseLabel,
    this.artworkAsset,
    this.bgAsset,
    this.mascotAsset,
    this.titleAsset,
    this.cardBaseColor,
    this.mascotScale = 1.0,
    this.mascotOffsetY = 0.0,
    this.requiresPlayers = true,
    this.supportsTimer = false,
    this.playerBadgeOverride,
  });

  final String id;
  final String title;
  final String shortDesc;
  final int minPlayers;
  final int maxPlayers;
  final int sortOrder;
  final String assetJsonPath;
  final Color accentColor;
  final Color bgColor;
  final Color gradientTop;
  final Color gradientBottom;
  final IconData icon;
  final String phaseLabel;

  /// Path ilustrasi opsional untuk kartu hero carousel / grid.
  final String? artworkAsset;

  /// Path komponen terpisah (background, maskot, title) dari folder ASSET/.
  final String? bgAsset;
  final String? mascotAsset;
  final String? titleAsset;
  final Color? cardBaseColor;
  final double mascotScale;
  final double mascotOffsetY;

  bool get hasLayeredAssets =>
      bgAsset != null && mascotAsset != null && titleAsset != null;

  /// False untuk game yang tidak wajib mengisi daftar pemain (contoh: Heads Up!).
  final bool requiresPlayers;

  /// True untuk game yang memakai pilihan durasi diskusi di Lobby.
  final bool supportsTimer;

  /// Label badge opsional jika tidak ingin format default `min-max Pemain`.
  final String? playerBadgeOverride;

  String get playerRangeLabel =>
      playerBadgeOverride ?? '$minPlayers–$maxPlayers Pemain';

  /// Daftar seluruh game yang tersedia di PassPlay, terurut berdasarkan [sortOrder].
  static const List<GameCatalogItem> catalog = [
    GameCatalogItem(
      id: 'undercover',
      title: 'Undercover',
      shortDesc: 'Temukan penyusup dari petunjuk kata rahasia sebelum waktu habis!',
      minPlayers: 3,
      maxPlayers: 16,
      sortOrder: 1,
      assetJsonPath: 'assets/games/undercover_words.json',
      accentColor: AppTheme.logoOrange,
      bgColor: AppTheme.undercoverBg,
      gradientTop: Color(0xFFFFB020),
      gradientBottom: Color(0xFFEA4C0D),
      icon: Icons.visibility_off_rounded,
      phaseLabel: 'FASE 1',
      artworkAsset: 'assets/images/games/undercover.png',
      bgAsset: 'assets/images/games/ASSET/UNDERCOVER/UNDERCOVER_BACKGROUND.jpeg',
      mascotAsset: 'assets/images/games/ASSET_TRIM/undercover/icon.png',
      titleAsset: 'assets/images/games/ASSET_TRIM/undercover/title.png',
      cardBaseColor: Color(0xFFBB300E),
      mascotScale: 1.12,
      supportsTimer: true,
    ),
    GameCatalogItem(
      id: 'spyfall',
      title: 'Spyfall',
      shortDesc: 'Tangkap Mata-mata lewat tanya jawab sebelum tebak lokasi!',
      minPlayers: 3,
      maxPlayers: 16,
      sortOrder: 2,
      assetJsonPath: 'assets/games/spyfall_locations.json',
      accentColor: Color(0xFF0EA5E9),
      bgColor: AppTheme.civilianBg,
      gradientTop: Color(0xFF22D3EE),
      gradientBottom: Color(0xFF026AA2),
      icon: Icons.location_searching_rounded,
      phaseLabel: 'FASE 1',
      artworkAsset: 'assets/images/games/spyfall.png',
      bgAsset: 'assets/images/games/ASSET/SPYFALL/SPYFALL_BACKGROUND.jpeg',
      mascotAsset: 'assets/images/games/ASSET_TRIM/spyfall/icon.png',
      titleAsset: 'assets/images/games/ASSET_TRIM/spyfall/title.png',
      cardBaseColor: Color(0xFF042944),
      supportsTimer: true,
    ),
    GameCatalogItem(
      id: 'chameleon',
      title: 'Chameleon',
      shortDesc: 'Grid 4×4 koordinat rahasia. Tangkap penyamarnya!',
      minPlayers: 3,
      maxPlayers: 16,
      sortOrder: 3,
      assetJsonPath: 'assets/games/chameleon_grids.json',
      accentColor: AppTheme.success,
      bgColor: AppTheme.successBg,
      gradientTop: Color(0xFF4ADE80),
      gradientBottom: Color(0xFF0D9488),
      icon: Icons.grid_view_rounded,
      phaseLabel: 'FASE 2',
      artworkAsset: 'assets/images/games/chameleon.png',
      bgAsset: 'assets/images/games/ASSET/CHAMELEON/CHAMELEON_BACKGROUND.jpeg',
      mascotAsset: 'assets/images/games/ASSET_TRIM/chameleon/icon.png',
      titleAsset: 'assets/images/games/ASSET_TRIM/chameleon/title.png',
      cardBaseColor: Color(0xFF094F31),
      mascotScale: 1.4,
      mascotOffsetY: 14,
      supportsTimer: true,
    ),
    GameCatalogItem(
      id: 'who_am_i',
      title: 'Who Am I',
      shortDesc: 'Lihat karakter semua teman kecuali dirimu sendiri!',
      minPlayers: 3,
      maxPlayers: 16,
      sortOrder: 4,
      assetJsonPath: 'assets/games/characters.json',
      accentColor: AppTheme.logoBlue,
      bgColor: AppTheme.civilianBg,
      gradientTop: Color(0xFF38BDF8),
      gradientBottom: Color(0xFF1D4ED8),
      icon: Icons.person_search_rounded,
      phaseLabel: 'FASE 2',
      artworkAsset: 'assets/images/games/who_am_i.jpg',
      bgAsset: 'assets/images/games/ASSET/WHO AM I/WHO AM I_BACKGROUND.jpeg',
      mascotAsset: 'assets/images/games/ASSET_TRIM/who_am_i/icon.png',
      titleAsset: 'assets/images/games/ASSET_TRIM/who_am_i/title.png',
      cardBaseColor: Color(0xFF0D2A57),
      mascotScale: 1.25,
      mascotOffsetY: -12,
      supportsTimer: true,
    ),
    GameCatalogItem(
      id: 'just_one',
      title: 'Just One',
      shortDesc: 'Co-op 1 kata petunjuk; duplikat otomatis hilang!',
      minPlayers: 3,
      maxPlayers: 16,
      sortOrder: 5,
      assetJsonPath: 'assets/games/just_one_words.json',
      accentColor: AppTheme.purple,
      bgColor: AppTheme.purpleBg,
      gradientTop: Color(0xFFA78BFA),
      gradientBottom: Color(0xFF6D28D9),
      icon: Icons.lightbulb_outline_rounded,
      phaseLabel: 'FASE 2',
      bgAsset: 'assets/images/games/ASSET/JUST ONE/JUST ONE_BACKGROUND.png',
      mascotAsset: 'assets/images/games/ASSET_TRIM/just_one/icon.png',
      titleAsset: 'assets/images/games/ASSET_TRIM/just_one/title.png',
      cardBaseColor: Color(0xFF401268),
      mascotScale: 1.18,
      mascotOffsetY: 0,
    ),
    GameCatalogItem(
      id: 'wavelength',
      title: 'Wavelength',
      shortDesc: 'Geser jarum spektrum 0–100 dari petunjuk Psychic!',
      minPlayers: 2,
      maxPlayers: 16,
      sortOrder: 6,
      assetJsonPath: 'assets/games/wavelength_spectrums.json',
      accentColor: Color(0xFF06B6D4),
      bgColor: AppTheme.civilianBg,
      gradientTop: Color(0xFF2DD4BF),
      gradientBottom: Color(0xFF0369A1),
      icon: Icons.tune_rounded,
      phaseLabel: 'FASE 3',
    ),
    GameCatalogItem(
      id: 'fake_artist',
      title: 'Fake Artist',
      shortDesc: 'Gambar 1 garis bergiliran, temukan yang palsu!',
      minPlayers: 3,
      maxPlayers: 16,
      sortOrder: 7,
      assetJsonPath: 'assets/games/fake_artist_words.json',
      accentColor: AppTheme.pink,
      bgColor: AppTheme.pinkBg,
      gradientTop: Color(0xFFF472B6),
      gradientBottom: Color(0xFFBE185D),
      icon: Icons.brush_rounded,
      phaseLabel: 'FASE 3',
    ),
    GameCatalogItem(
      id: 'heads_up',
      title: 'Heads Up!',
      shortDesc: 'Sensor miring HP di dahi (Benar / Pass)!',
      minPlayers: 2,
      maxPlayers: 16,
      sortOrder: 8,
      assetJsonPath: 'assets/games/heads_up_decks.json',
      accentColor: AppTheme.success,
      bgColor: AppTheme.successBg,
      gradientTop: Color(0xFF84CC16),
      gradientBottom: Color(0xFF15803D),
      icon: Icons.screen_rotation_rounded,
      phaseLabel: 'FASE 3',
      requiresPlayers: false,
      playerBadgeOverride: '2+ Pemain',
    ),
    GameCatalogItem(
      id: 'werewolf',
      title: 'Werewolf',
      shortDesc: 'Fase Malam → Pagi → Diskusi → Voting + TTS!',
      minPlayers: 4,
      maxPlayers: 16,
      sortOrder: 9,
      assetJsonPath: '',
      accentColor: Color(0xFF6366F1),
      bgColor: AppTheme.purpleBg,
      gradientTop: Color(0xFF818CF8),
      gradientBottom: Color(0xFF312E81),
      icon: Icons.nights_stay_rounded,
      phaseLabel: 'FASE 4',
      supportsTimer: true,
    ),
  ];

  static List<GameCatalogItem> get sortedCatalog {
    final list = List<GameCatalogItem>.of(catalog);
    list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }
}
