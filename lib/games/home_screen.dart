import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/models/game_catalog_item.dart';
import '../core/theme/app_theme.dart';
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
        systemNavigationBarColor: Color(0xFF0A2E75),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFF0B3F9E),
        body: Stack(
          children: [
            // Background royal blue dengan aksen gelombang & titik dekoratif
            const Positioned.fill(
              child: CustomPaint(painter: _ArcadeBgPainter()),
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

                  // Banner Lobby
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: _buildLobbyBanner(),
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
        Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF7DD3FC),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF02AFEB).withValues(alpha: 0.45),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              'assets/images/passplay_logo.png',
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PASSPLAY',
                style: AppTheme.mono(
                  size: 21,
                  weight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 1.4,
                ),
              ),
              Text(
                '${_games.length} game offline • pass-and-play',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.white.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        // Trophy (Skor)
        _HeaderCircleButton(
          tooltip: 'Papan skor sesi',
          bgColor: const Color(0xFFFEC409),
          borderColor: const Color(0xFFFFE580),
          icon: Icons.emoji_events_rounded,
          iconColor: const Color(0xFFB45309),
          onTap: _openScoreboard,
        ),
        const SizedBox(width: 8),
        // Paket Kata
        _HeaderCircleButton(
          tooltip: 'Paket kata kustom',
          bgColor: const Color(0xFF1D4ED8).withValues(alpha: 0.72),
          borderColor: Colors.white.withValues(alpha: 0.3),
          icon: Icons.style_rounded,
          iconColor: Colors.white,
          onTap: _openCustomPacks,
        ),
        const SizedBox(width: 8),
        // Settings / Pengaturan tampilan
        _HeaderCircleButton(
          tooltip: 'Pengaturan',
          bgColor: const Color(0xFF1D4ED8).withValues(alpha: 0.72),
          borderColor: Colors.white.withValues(alpha: 0.3),
          icon: Icons.settings_rounded,
          iconColor: Colors.white,
          onTap: _showSettingsSheet,
        ),
      ],
    );
  }

  Widget _buildLobbyBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1246A6).withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF60A5FA).withValues(alpha: 0.45),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Text('🎉', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Pilih kartu game favoritmu, lalu atur pemain di Lobby!',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.95),
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _openLobby(_activeGame),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF8C2B), Color(0xFFEF4B0F)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: const Color(0xFFFFCFA0).withValues(alpha: 0.65),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFEF4B0F).withValues(alpha: 0.45),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'LOBBY',
                      style: AppTheme.mono(
                        size: 11.5,
                        weight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionBar() {
    return Row(
      children: [
        RichText(
          text: TextSpan(
            style: AppTheme.mono(
              size: 16,
              weight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
            children: const [
              TextSpan(text: 'PILIH ', style: TextStyle(color: Colors.white)),
              TextSpan(
                text: 'GAME',
                style: TextStyle(color: Color(0xFFFEC409)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 2,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: _isGridMode
              ? 'Ubah ke tampilan Carousel (1-1)'
              : 'Ubah ke tampilan Grid (2 kolom)',
          child: Material(
            color: const Color(0xFF1D4ED8).withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: _toggleLayoutMode,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _isGridMode
                        ? const Color(0xFFFEC409)
                        : Colors.white.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  _isGridMode
                      ? Icons.view_carousel_rounded
                      : Icons.grid_view_rounded,
                  color: const Color(0xFFFEC409),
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

              // Tombol panah kiri
              if (_currentIndex > 0)
                Positioned(
                  left: 6,
                  child: _CarouselArrowButton(
                    icon: Icons.chevron_left_rounded,
                    onTap: () => _jumpToPage(_currentIndex - 1),
                  ),
                ),

              // Tombol panah kanan
              if (_currentIndex < _games.length - 1)
                Positioned(
                  right: 6,
                  child: _CarouselArrowButton(
                    icon: Icons.chevron_right_rounded,
                    onTap: () => _jumpToPage(_currentIndex + 1),
                  ),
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
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              height: 62,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF103F9A).withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFF60A5FA).withValues(alpha: 0.4),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _NavItem(
                    icon: Icons.home_rounded,
                    label: 'Home',
                    isActive: true,
                    onTap: () {
                      if (_isGridMode) _toggleLayoutMode();
                      _jumpToPage(0);
                    },
                  ),
                  _NavItem(
                    icon: Icons.groups_rounded,
                    label: 'Lobby',
                    onTap: () => _openLobby(_activeGame),
                  ),
                  const SizedBox(width: 62), // ruang tombol tengah
                  _NavItem(
                    icon: Icons.emoji_events_outlined,
                    label: 'Skor',
                    onTap: _openScoreboard,
                  ),
                  _NavItem(
                    icon: Icons.style_outlined,
                    label: 'Paket',
                    onTap: _openCustomPacks,
                  ),
                ],
              ),
            ),
            // Tombol tengah Games (toggle Carousel/Grid)
            Positioned(
              top: -14,
              child: GestureDetector(
                onTap: _toggleLayoutMode,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFE566), Color(0xFFF5A600)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFFFFF3B0),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFEC409).withValues(alpha: 0.55),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        _isGridMode
                            ? Icons.grid_view_rounded
                            : Icons.sports_esports_rounded,
                        color: const Color(0xFF451A03),
                        size: 26,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isGridMode ? 'Grid' : 'Games',
                      style: AppTheme.mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: const Color(0xFFFEC409),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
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
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: [game.gradientTop, game.gradientBottom],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.65),
          width: 2.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: game.gradientTop.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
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
                              const Spacer(),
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
                                          borderRadius:
                                              BorderRadius.circular(999),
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
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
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
                                          color: Colors.white
                                              .withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.6),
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
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [game.gradientTop, game.gradientBottom],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.5),
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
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
    );
  }
}

class _ComingSoonGridCard extends StatelessWidget {
  const _ComingSoonGridCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.35),
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Color(0xFFFEC409),
              size: 22,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Coming Soon',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Game fase berikutnya sedang disiapkan.',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              color: Colors.white.withValues(alpha: 0.8),
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({
    required this.tooltip,
    required this.bgColor,
    required this.borderColor,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  final String tooltip;
  final Color bgColor;
  final Color borderColor;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bgColor,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 1.6),
            ),
            child: Icon(icon, color: iconColor, size: 21),
          ),
        ),
      ),
    );
  }
}

class _CarouselArrowButton extends StatelessWidget {
  const _CarouselArrowButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF1D4ED8).withValues(alpha: 0.82),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.65),
              width: 1.5,
            ),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? const Color(0xFFFEC409)
        : Colors.white.withValues(alpha: 0.82);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArcadeBgPainter extends CustomPainter {
  const _ArcadeBgPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF0A3A9B), Color(0xFF0B55C4), Color(0xFF082D78)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Gelombang lembut biru terang di atas & tengah
    final wavePaint = Paint()
      ..color = const Color(0xFF1E88E5).withValues(alpha: 0.25);
    final wave1 = Path()
      ..moveTo(0, size.height * 0.16)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.06,
        size.width,
        size.height * 0.22,
      )
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(wave1, wavePaint);

    final wave2 = Path()
      ..moveTo(0, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.68,
        size.width,
        size.height * 0.84,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(wave2, Paint()..color = const Color(0xFF0284C7).withValues(alpha: 0.22));

    // Aksen pita kuning di pojok kiri bawah
    final yellowRibbon = Path()
      ..moveTo(0, size.height * 0.80)
      ..quadraticBezierTo(
        size.width * 0.14,
        size.height * 0.86,
        size.width * 0.32,
        size.height * 0.96,
      )
      ..lineTo(0, size.height * 0.91)
      ..close();
    canvas.drawPath(
      yellowRibbon,
      Paint()..color = const Color(0xFFFEC409).withValues(alpha: 0.85),
    );

    // Pola titik dekoratif kiri & kanan
    final dotPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14);
    for (int r = 0; r < 5; r++) {
      for (int c = 0; c < 3; c++) {
        canvas.drawCircle(
          Offset(14.0 + c * 11.0, size.height * 0.36 + r * 11.0),
          2.2,
          dotPaint,
        );
        canvas.drawCircle(
          Offset(size.width - 14.0 - c * 11.0, size.height * 0.80 + r * 11.0),
          2.2,
          dotPaint,
        );
      }
    }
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
