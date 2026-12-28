import 'package:material_ui/material_ui.dart';
import '../core/models/game_catalog_item.dart';
import '../core/theme/app_theme.dart';
import '../data/local_storage.dart';
import 'lobby_screen.dart';
import 'scoreboard_screen.dart';
import 'undercover/custom_packs_screen.dart';

/// Home Screen PassPlay berupa katalog kartu game (mode terang, fun & colorful).
/// Mengklik kartu game akan membuka [LobbyScreen] untuk manajemen pemain & opsi sesi.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _openScoreboard(BuildContext context) async {
    final players = await LocalStorage.loadPlayers();
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ScoreboardScreen(players: players),
      ),
    );
  }

  void _openLobby(BuildContext context, GameCatalogItem game) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LobbyScreen(game: game),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final games = GameCatalogItem.sortedCatalog;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header dengan logo resmi PassPlay
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppTheme.logoBlue.withValues(alpha: 0.25),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.logoBlue.withValues(alpha: 0.14),
                                blurRadius: 12,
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
                              RichText(
                                text: TextSpan(
                                  style: AppTheme.mono(
                                    size: 22,
                                    weight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                  ),
                                  children: const [
                                    TextSpan(
                                      text: 'PASS',
                                      style: TextStyle(color: AppTheme.logoBlue),
                                    ),
                                    TextSpan(
                                      text: 'PLAY',
                                      style: TextStyle(color: AppTheme.logoOrange),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${games.length} game offline • pass-and-play',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Paket kata kustom',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const CustomPacksScreen(),
                            ),
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: AppTheme.undercoverBg,
                            side: BorderSide(
                              color: AppTheme.logoOrange.withValues(alpha: 0.25),
                            ),
                          ),
                          icon: const Icon(
                            Icons.collections_bookmark_rounded,
                            color: AppTheme.logoOrange,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Papan skor sesi',
                          onPressed: () => _openScoreboard(context),
                          style: IconButton.styleFrom(
                            backgroundColor: AppTheme.spyBg,
                            side: BorderSide(
                              color: AppTheme.spy.withValues(alpha: 0.35),
                            ),
                          ),
                          icon: const Icon(
                            Icons.leaderboard_rounded,
                            color: AppTheme.spy,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.civilianBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.logoBlue.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.celebration_rounded,
                            color: AppTheme.logoBlue,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Pilih kartu game favoritmu, lalu atur pemain di Lobby!',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary.withValues(alpha: 0.85),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'PILIH GAME',
                      style: AppTheme.mono(
                        size: 12,
                        weight: FontWeight.w700,
                        color: AppTheme.textMuted,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.90,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    if (index < games.length) {
                      final game = games[index];
                      return _GameCatalogCard(
                        game: game,
                        onTap: () => _openLobby(context, game),
                      );
                    }
                    return const _ComingSoonCard();
                  },
                  childCount: games.length + 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GameCatalogCard extends StatelessWidget {
  const _GameCatalogCard({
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
        boxShadow: [
          BoxShadow(
            color: game.accentColor.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: game.accentColor.withValues(alpha: 0.28),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: game.accentColor,
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: [
                          BoxShadow(
                            color: game.accentColor.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(
                        game.icon,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: game.bgColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        game.phaseLabel,
                        style: AppTheme.mono(
                          size: 9,
                          weight: FontWeight.w700,
                          color: game.accentColor,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  game.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                Expanded(
                  child: Text(
                    game.shortDesc,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: game.bgColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          game.playerRangeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.mono(
                            size: 10,
                            weight: FontWeight.w700,
                            color: game.accentColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: game.accentColor,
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

class _ComingSoonCard extends StatelessWidget {
  const _ComingSoonCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.border,
          width: 1.5,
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
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: AppTheme.border),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: AppTheme.logoYellow,
              size: 22,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Coming Soon',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Game fase berikutnya sedang disiapkan.',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textMuted,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
