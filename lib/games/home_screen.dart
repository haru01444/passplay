import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/models/game_catalog_item.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_shapes.dart';
import '../core/theme/app_text_styles.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/audio_service.dart';
import '../core/widgets/pp_bottom_navigation.dart';
import '../core/widgets/pp_button.dart';
import '../core/widgets/pp_game_card.dart';
import '../core/widgets/pp_panel.dart';
import '../data/local_storage.dart';
import 'lobby_screen.dart';
import 'scoreboard_screen.dart';
import 'undercover/custom_packs_screen.dart';

/// Home Screen PassPlay dengan tampilan game-style yang playful & penuh warna.
/// Mendukung toggle antara mode **Carousel (1-1 spotlight)** dan **Grid (2 kolom)**.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<GameCatalogItem> _games = GameCatalogItem.sortedCatalog;
  late final PageController _pageController;

  bool _isGridMode = false;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.78);
    _loadLayoutPreference();
    AudioService.instance.init();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadLayoutPreference() async {
    final saved = await LocalStorage.loadHomeLayout();
    if (!mounted) return;
    setState(() {
      _isGridMode = saved == 'grid';
    });
  }

  void _toggleLayoutMode() {
    setState(() {
      _isGridMode = !_isGridMode;
    });
    LocalStorage.saveHomeLayout(_isGridMode ? 'grid' : 'carousel');
  }

  void _jumpToPage(int index) {
    if (!_pageController.hasClients) return;
    final clamped = index.clamp(0, _games.length - 1);
    _pageController.animateToPage(
      clamped,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _openScoreboard() async {
    final players = await LocalStorage.loadPlayers();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ScoreboardScreen(players: players),
      ),
    );
  }

  void _openCustomPacks() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const CustomPacksScreen(),
      ),
    );
  }

  void _openLobby(GameCatalogItem game) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LobbyScreen(game: game),
      ),
    );
  }

  void _showSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'PENGATURAN TAMPILAN',
                style: AppTheme.mono(
                  size: 15,
                  weight: FontWeight.w800,
                  color: AppTheme.logoBlue,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Mode Grid (2 Kolom)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  _isGridMode
                      ? 'Menampilkan semua game dalam grid 2 kolom.'
                      : 'Menampilkan kartu game satu per satu (Carousel).',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
                value: _isGridMode,
                onChanged: (_) {
                  _toggleLayoutMode();
                  Navigator.of(ctx).pop();
                },
              ),
              StatefulBuilder(
                builder: (_, setSheetState) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Efek Suara (SFX)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Suara klik tombol & geser kartu.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        value: AudioService.instance.sfxEnabled,
                        onChanged: (val) async {
                          await AudioService.instance.setSfxEnabled(val);
                          if (val) AudioService.instance.playTap();
                          setSheetState(() {});
                        },
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Musik Latar (BGM)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Opsional — taruh file di assets/audio/bgm_home.mp3.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        value: AudioService.instance.bgmEnabled,
                        onChanged: (val) async {
                          await AudioService.instance.setBgmEnabled(val);
                          if (val) await AudioService.instance.playHomeBgm();
                          setSheetState(() {});
                        },
                      ),
                    ],
                  );
                },
              ),
              const Divider(height: 24),
              const Text(
                'PassPlay • 100% Offline Pass-and-Play Party Games',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  GameCatalogItem get _activeGame =>
      _games[_currentIndex.clamp(0, _games.length - 1)];

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.deepNavy,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.midnightBlue,
        body: Stack(
          children: [
            // Background Midnight Blue + subtle Ambient Geometry (Handoff V2.1 - LOCKED)
            const Positioned.fill(
              child: CustomPaint(painter: _AmbientGeometryPainter()),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
                    child: _buildHeader(),
                  ),

                  // Section Header + Toggle Grid / Carousel
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 18, 10),
                    child: _buildSectionBar(),
                  ),

                  // Konten utama: Carousel (1-1) atau Grid (2 kolom)
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: _isGridMode
                          ? _buildGridView()
                          : _buildCarouselView(),
                    ),
                  ),

                  // Bottom Navigation Bar mengambang
                  _buildBottomNav(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Image.asset(
          'assets/images/brand/logo.png',
          width: 48,
          height: 48,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: Image.asset(
              'assets/images/brand/title_faceted.png',
              height: 26,
              fit: BoxFit.contain,
              alignment: Alignment.centerLeft,
              semanticLabel: 'PASSPLAY',
            ),
          ),
        ),
        // Settings / Pengaturan tampilan
        _HeaderUtilityButton(
          tooltip: 'Pengaturan',
          bgColor: AppColors.surfaceBlue,
          borderColor: AppColors.surfaceEdge,
          depthColor: AppColors.deepNavy,
          icon: Icons.settings_rounded,
          iconColor: AppColors.warmCream,
          onTap: _showSettingsSheet,
        ),
      ],
    );
  }

  Widget _buildSectionBar() {
    return Row(
      children: [
        RichText(
          text: TextSpan(
            style: AppTextStyles.sectionHeading(),
            children: const [
              TextSpan(
                text: 'PILIH ',
                style: TextStyle(color: AppColors.warmCream),
              ),
              TextSpan(
                text: 'GAME',
                style: TextStyle(color: AppColors.actionGold),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 2,
            color: AppColors.surfaceEdge,
          ),
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: _isGridMode
              ? 'Ubah ke tampilan Carousel (1-1)'
              : 'Ubah ke tampilan Grid (2 kolom)',
          child: Material(
            color: AppColors.surfaceBlue,
            shape: ChamferedShapeBorder(
              chamfer: AppShapes.utilityChamfer,
              side: BorderSide(
                color: _isGridMode ? AppColors.actionGold : AppColors.surfaceEdge,
                width: 1.5,
              ),
            ),
            child: InkWell(
              onTap: _toggleLayoutMode,
              customBorder: const ChamferedShapeBorder(
                chamfer: AppShapes.utilityChamfer,
              ),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  _isGridMode
                      ? Icons.view_carousel_rounded
                      : Icons.grid_view_rounded,
                  color: AppColors.actionGold,
                  size: 21,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCarouselView() {
    return Column(
      key: const ValueKey('carousel_view'),
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              PageView.builder(
                controller: _pageController,
                itemCount: _games.length,
                onPageChanged: (index) {
                  setState(() => _currentIndex = index);
                  AudioService.instance.playSlide();
                },
                itemBuilder: (context, index) {
                  final game = _games[index];
                  return AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, child) {
                      double value = 1.0;
                      if (_pageController.position.haveDimensions) {
                        final page = _pageController.page ?? _currentIndex.toDouble();
                        value = (1 - ((page - index).abs() * 0.14)).clamp(0.86, 1.0);
                      } else {
                        value = index == _currentIndex ? 1.0 : 0.88;
                      }
                      return Center(
                        child: Transform.scale(
                          scale: value,
                          child: Opacity(
                            opacity: value.clamp(0.75, 1.0),
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: _HeroGameCard(
                        game: game,
                        onPlay: () => _openLobby(game),
                        onSetup: () => _openLobby(game),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Indikator titik halaman
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_games.length, (i) {
            final active = i == _currentIndex;
            return GestureDetector(
              onTap: () => _jumpToPage(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: active ? 18 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: active
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: active ? 1.0 : 0.6),
                    width: 1.2,
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _buildGridView() {
    return GridView.builder(
      key: const ValueKey('grid_view'),
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.86,
      ),
      itemCount: _games.length + 1,
      itemBuilder: (context, index) {
        if (index < _games.length) {
          final game = _games[index];
          return _GridGameCard(
            game: game,
            onTap: () => _openLobby(game),
          );
        }
        return const _ComingSoonGridCard();
      },
    );
  }

  Widget _buildBottomNav() {
    return PpBottomNavigation(
      items: [
        PpNavDestination(
          icon: Icons.home_rounded,
          label: 'Home',
          isActive: !_isGridMode,
          onTap: () {
            if (_isGridMode) _toggleLayoutMode();
            _jumpToPage(0);
          },
        ),
        PpNavDestination(
          icon: Icons.groups_rounded,
          label: 'Lobby',
          onTap: () => _openLobby(_activeGame),
        ),
        PpNavDestination(
          icon: _isGridMode
              ? Icons.grid_view_rounded
              : Icons.sports_esports_rounded,
          label: _isGridMode ? 'Grid' : 'Games',
          isActive: _isGridMode,
          onTap: _toggleLayoutMode,
        ),
        PpNavDestination(
          icon: Icons.emoji_events_outlined,
          label: 'Skor',
          onTap: _openScoreboard,
        ),
        PpNavDestination(
          icon: Icons.style_outlined,
          label: 'Paket',
          onTap: _openCustomPacks,
        ),
      ],
    );
  }
}

class _HeroGameCard extends StatelessWidget {
  const _HeroGameCard({
    required this.game,
    required this.onPlay,
    required this.onSetup,
  });

  final GameCatalogItem game;
  final VoidCallback onPlay;
  final VoidCallback onSetup;

  @override
  Widget build(BuildContext context) {
    // LOCKED: UNDERCOVER uses Warm Cream + Orange frame.
    // Other games use provisional frame derived from existing palette (PENDING approval).
    final frameTheme = game.id == 'undercover'
        ? GameCardFrameTheme.undercover
        : GameCardFrameTheme.provisionalFrom(
            game.cardBaseColor ?? game.gradientBottom,
            game.accentColor,
          );

    return PpGameCardFrame(
      frameTheme: frameTheme,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [game.gradientTop, game.gradientBottom],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Stack(
          children: [
            if (game.hasLayeredAssets) ...[
              // Dasar solid sesuai warna tepi bawah background
              Positioned.fill(
                child: ColoredBox(
                  color: game.cardBaseColor ?? game.gradientBottom,
                ),
              ),
              // Background 1:1 cukup di bagian atas (fitWidth agar tidak ter-zoom/terpotong)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        game.bgAsset!,
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                      ),
                      // Gradasi halus ke warna dasar kartu di tepi bawah background
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: IgnorePointer(
                          child: Container(
                            height: 90,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  (game.cardBaseColor ?? game.gradientBottom)
                                      .withValues(alpha: 0.0),
                                  game.cardBaseColor ?? game.gradientBottom,
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else
              // Sunburst lembut di bagian atas kartu
              Positioned.fill(
                child: CustomPaint(
                  painter: _SunburstPainter(
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
              ),
            // Konten kartu
            Column(
              children: [
                // Area ilustrasi atas
                Expanded(
                  flex: 11,
                  child: game.hasLayeredAssets
                      ? Stack(
                          fit: StackFit.expand,
                          clipBehavior: Clip.none,
                          children: [
                            // Maskot trimmed, menempel tepat di belakang & atas title
                            Positioned(
                              left: 34,
                              right: 34,
                              top: 34,
                              bottom: 32,
                              child: Transform.translate(
                                offset: Offset(0, game.mascotOffsetY),
                                child: Transform.scale(
                                  scale: game.mascotScale,
                                  alignment: Alignment.topCenter,
                                  child: Image.asset(
                                    game.mascotAsset!,
                                    fit: BoxFit.contain,
                                    alignment: Alignment.topCenter,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : game.artworkAsset != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              game.artworkAsset!,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                            ),
                            // Gradasi bawah agar menyatu mulus ke warna kartu
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                height: 70,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      game.gradientBottom.withValues(alpha: 0.0),
                                      game.gradientBottom.withValues(alpha: 0.85),
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : Center(
                          child: Container(
                            width: 126,
                            height: 126,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.2),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.65),
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Icon(
                              game.icon,
                              size: 64,
                              color: Colors.white,
                            ),
                          ),
                        ),
                ),

                // Area judul (hanya jika belum ada asset judul), deskripsi, badge, tombol
                game.hasLayeredAssets
                    ? Expanded(
                        flex: 9,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                          child: Column(
                            children: [
                              Text(
                                game.shortDesc,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.body(
                                  color: AppColors.warmCream,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: ShapeDecoration(
                                  color: Colors.black.withValues(alpha: 0.28),
                                  shape: ChamferedShapeBorder(
                                    chamfer: 6,
                                    side: BorderSide(
                                      color: AppColors.warmCream
                                          .withValues(alpha: 0.32),
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.groups_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${game.playerRangeLabel} • Offline',
                                      style: AppTextStyles.metadata(
                                        color: AppColors.warmCream,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  PpButton(
                                    label: 'MAIN SEKARANG',
                                    trailingIcon: Icons.chevron_right_rounded,
                                    variant: PpButtonVariant.primary,
                                    height: 48,
                                    onPressed: onPlay,
                                  ),
                                  const SizedBox(height: 8),
                                  PpButton(
                                    label: 'Atur Pemain',
                                    variant: PpButtonVariant.secondary,
                                    height: 48,
                                    secondaryFill:
                                        Colors.black.withValues(alpha: 0.24),
                                    secondaryBorder: AppColors.warmCream
                                        .withValues(alpha: 0.55),
                                    onPressed: onSetup,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!game.hasLayeredAssets) ...[
                        Transform.rotate(
                          angle: -0.025,
                          child: Text(
                            game.title.toUpperCase(),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.mono(
                              size: 27,
                              weight: FontWeight.w900,
                              color: const Color(0xFFFFFBEB),
                              letterSpacing: 1.0,
                            ).copyWith(
                              shadows: const [
                                Shadow(
                                  color: Color(0xAA451A03),
                                  offset: Offset(0, 3),
                                  blurRadius: 0,
                                ),
                                Shadow(
                                  color: Color(0x55000000),
                                  offset: Offset(0, 6),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                      Text(
                        game.shortDesc,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.white.withValues(alpha: 0.95),
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.groups_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${game.playerRangeLabel} • Offline',
                              style: AppTheme.mono(
                                size: 10.5,
                                weight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            flex: 6,
                            child: GestureDetector(
                              onTap: onPlay,
                              child: Container(
                                height: 46,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFFEE58),
                                      Color(0xFFFBC02D),
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: const Color(0xFFFFF9C4),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFB45309)
                                          .withValues(alpha: 0.5),
                                      blurRadius: 0,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'MAIN SEKARANG',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF3E1C00),
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                    SizedBox(width: 3),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18,
                                      color: Color(0xFF3E1C00),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 4,
                            child: GestureDetector(
                              onTap: onSetup,
                              child: Container(
                                height: 46,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.6),
                                    width: 1.4,
                                  ),
                                ),
                                child: const Text(
                                  'Atur Pemain',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (game.hasLayeredAssets)
              Positioned(
                left: 12,
                right: 12,
                top: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: Center(
                    child: Image.asset(
                      game.titleAsset!,
                      fit: BoxFit.contain,
                      alignment: Alignment.center,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GridGameCard extends StatelessWidget {
  const _GridGameCard({
    required this.game,
    required this.onTap,
  });

  final GameCatalogItem game;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final frameTheme = game.id == 'undercover'
        ? GameCardFrameTheme.undercover
        : GameCardFrameTheme.provisionalFrom(
            game.cardBaseColor ?? game.gradientBottom,
            game.accentColor,
          );

    return PpGameCardFrame(
      frameTheme: frameTheme,
      chamfer: 14,
      frameThickness: 3.5,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [game.gradientTop, game.gradientBottom],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        color: Colors.white.withValues(alpha: 0.22),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.6),
                          width: 1.4,
                        ),
                      ),
                      child: game.mascotAsset != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: Image.asset(
                                game.mascotAsset!,
                                fit: BoxFit.cover,
                              ),
                            )
                          : game.artworkAsset != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: Image.asset(
                                game.artworkAsset!,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Icon(
                              game.icon,
                              color: Colors.white,
                              size: 25,
                            ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        game.phaseLabel,
                        style: AppTheme.mono(
                          size: 9,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  game.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: Text(
                    game.shortDesc,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Colors.white.withValues(alpha: 0.92),
                      height: 1.25,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEC409),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          game.playerRangeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.mono(
                            size: 9.5,
                            weight: FontWeight.w800,
                            color: const Color(0xFF3E1C00),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class _ComingSoonGridCard extends StatelessWidget {
  const _ComingSoonGridCard();

  @override
  Widget build(BuildContext context) {
    return PpPanel(
      level: PpSurfaceLevel.secondary,
      padding: const EdgeInsets.all(14),
      chamfer: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const ShapeDecoration(
              color: AppColors.surfaceBlueDark,
              shape: ChamferedShapeBorder(
                chamfer: 8,
                side: BorderSide(color: AppColors.surfaceEdge, width: 1.2),
              ),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.actionGold,
              size: 22,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Coming Soon',
            style: AppTextStyles.componentHeading(color: AppColors.warmCream)
                .copyWith(fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'Game fase berikutnya sedang disiapkan.',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.metadata(color: AppColors.mutedBlue),
          ),
        ],
      ),
    );
  }
}

class _HeaderUtilityButton extends StatelessWidget {
  const _HeaderUtilityButton({
    required this.tooltip,
    required this.bgColor,
    required this.borderColor,
    required this.depthColor,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  final String tooltip;
  final Color bgColor;
  final Color borderColor;
  final Color depthColor;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            customBorder: const ChamferedShapeBorder(
              chamfer: AppShapes.utilityChamfer,
            ),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: ShapeDecoration(
                    color: bgColor,
                    shape: ChamferedShapeBorder(
                      chamfer: AppShapes.utilityChamfer,
                      side: BorderSide(color: borderColor, width: 1.4),
                    ),
                    shadows: [
                      BoxShadow(
                        color: depthColor,
                        offset: const Offset(0, 2.5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Midnight Blue + subtle Ambient Geometry background (Handoff V2.1 Section 2 - LOCKED).
class _AmbientGeometryPainter extends CustomPainter {
  const _AmbientGeometryPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          AppColors.midnightBlue,
          Color(0xFF0E2644),
          AppColors.deepNavy,
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Subtle large geometric facets (kept quiet so artwork stays hero)
    final topFacet = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.62, 0)
      ..lineTo(w * 0.28, h * 0.26)
      ..lineTo(0, h * 0.18)
      ..close();
    canvas.drawPath(
      topFacet,
      Paint()..color = AppColors.surfaceBlue.withValues(alpha: 0.42),
    );

    final rightFacet = Path()
      ..moveTo(w, h * 0.12)
      ..lineTo(w, h * 0.56)
      ..lineTo(w * 0.68, h * 0.38)
      ..close();
    canvas.drawPath(
      rightFacet,
      Paint()..color = AppColors.brandCyan.withValues(alpha: 0.05),
    );

    final bottomLeftFacet = Path()
      ..moveTo(0, h * 0.72)
      ..lineTo(w * 0.38, h * 0.92)
      ..lineTo(w * 0.18, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      bottomLeftFacet,
      Paint()..color = AppColors.surfaceBlue.withValues(alpha: 0.38),
    );

    // Restrained corner brand accent chips (echoing reference V2.1 boards)
    final tlAccent = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.14, 0)
      ..lineTo(0, h * 0.055)
      ..close();
    canvas.drawPath(
      tlAccent,
      Paint()..color = AppColors.brandOrange.withValues(alpha: 0.16),
    );

    final brAccent = Path()
      ..moveTo(w, h * 0.88)
      ..lineTo(w, h)
      ..lineTo(w * 0.74, h)
      ..close();
    canvas.drawPath(
      brAccent,
      Paint()..color = AppColors.actionGold.withValues(alpha: 0.14),
    );

    // Hairline geometric diagonal guides
    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = AppColors.brandCyan.withValues(alpha: 0.07);
    canvas.drawLine(Offset(0, h * 0.22), Offset(w * 0.45, 0), linePaint);
    canvas.drawLine(Offset(w * 0.58, h), Offset(w, h * 0.76), linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SunburstPainter extends CustomPainter {
  const _SunburstPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.30);
    final radius = size.longestSide * 0.95;
    final paint = Paint()..color = color;
    const rays = 12;
    const step = (math.pi * 2) / rays;

    for (int i = 0; i < rays; i += 2) {
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(
          Rect.fromCircle(center: center, radius: radius),
          i * step,
          step * 0.72,
          false,
        )
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SunburstPainter oldDelegate) =>
      oldDelegate.color != color;
}
