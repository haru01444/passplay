import 'package:material_ui/material_ui.dart';
import '../core/models/player.dart';
import '../core/theme/app_theme.dart';
import '../data/local_storage.dart';

/// Papan peringkat dan skor antar ronde selama sesi berlangsung.
class ScoreboardScreen extends StatefulWidget {
  const ScoreboardScreen({
    super.key,
    required this.players,
  });

  final List<Player> players;

  @override
  State<ScoreboardScreen> createState() => _ScoreboardScreenState();
}

class _ScoreboardScreenState extends State<ScoreboardScreen> {
  Map<String, int> _scores = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadScores();
  }

  Future<void> _loadScores() async {
    final scores = await LocalStorage.loadScores();
    if (!mounted) return;
    setState(() {
      _scores = scores;
      _isLoading = false;
    });
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset skor sesi?'),
        content: const Text(
          'Semua poin pemain akan dikembalikan ke 0.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.danger,
              foregroundColor: Colors.white,
              minimumSize: const Size(110, 42),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await LocalStorage.resetScores();
    if (!mounted) return;
    setState(() => _scores = {});
  }

  @override
  Widget build(BuildContext context) {
    final sorted = List<Player>.from(widget.players)
      ..sort((a, b) {
        final scoreDiff = (_scores[b.id] ?? 0).compareTo(_scores[a.id] ?? 0);
        if (scoreDiff != 0) return scoreDiff;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    final hasAnyPoints = sorted.any((p) => (_scores[p.id] ?? 0) > 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('PAPAN SKOR SESI'),
        actions: [
          if (hasAnyPoints)
            IconButton(
              tooltip: 'Reset skor',
              onPressed: _confirmReset,
              icon: const Icon(
                Icons.restart_alt_rounded,
                color: AppTheme.danger,
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : sorted.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Belum ada pemain di daftar.',
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: const Text(
                            'Skor bertambah otomatis tiap ronde selesai:\n'
                            '• Undercover: Warga +1, Undercover +2, Mr. White +3\n'
                            '• Spyfall: Warga Lokal +1, Mata-mata +2',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Expanded(
                          child: ListView.separated(
                            itemCount: sorted.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final player = sorted[index];
                              final pts = _scores[player.id] ?? 0;
                              final isLeader = index == 0 && pts > 0;
                              final rankColor = isLeader
                                  ? AppTheme.spy
                                  : index == 1 && pts > 0
                                      ? AppTheme.mrWhite
                                      : index == 2 && pts > 0
                                          ? AppTheme.undercover
                                          : AppTheme.textMuted;

                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: isLeader
                                      ? AppTheme.spyBg
                                      : AppTheme.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isLeader
                                        ? AppTheme.spy.withValues(alpha: 0.6)
                                        : AppTheme.border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 34,
                                      child: Text(
                                        '#${index + 1}',
                                        style: AppTheme.mono(
                                          size: 16,
                                          weight: FontWeight.w800,
                                          color: rankColor,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        player.name,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.surfaceElevated,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: isLeader
                                              ? AppTheme.spy
                                              : AppTheme.border,
                                        ),
                                      ),
                                      child: Text(
                                        '$pts pts',
                                        style: AppTheme.mono(
                                          size: 13,
                                          weight: FontWeight.w700,
                                          color: isLeader
                                              ? AppTheme.spy
                                              : AppTheme.civilian,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}
