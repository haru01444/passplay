import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../data/json_loader.dart';
import '../../shared_widgets/countdown_timer.dart';
import '../../shared_widgets/hold_to_reveal.dart';
import '../../shared_widgets/pass_screen.dart';

enum _WhoAmIPhase { loading, error, pass, reveal, play }

class WhoAmIScreen extends StatefulWidget {
  const WhoAmIScreen({
    super.key,
    required this.players,
    required this.discussionMinutes,
  });

  final List<Player> players;
  final int discussionMinutes;

  @override
  State<WhoAmIScreen> createState() => _WhoAmIScreenState();
}

class _WhoAmIScreenState extends State<WhoAmIScreen> {
  final Random _rng = Random();
  _WhoAmIPhase _phase = _WhoAmIPhase.loading;
  String? _error;
  List<String> _characterBank = const [];
  Map<String, String> _assignments = {};
  final Set<String> _guessedPlayerIds = {};
  int _currentPlayerIndex = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final chars = await JsonLoader.loadCharacters();
      if (!mounted) return;
      _characterBank = chars;
      _startRound();
    } on AssetLoadException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _phase = _WhoAmIPhase.error;
      });
    }
  }

  void _startRound() {
    final pool = List<String>.from(_characterBank)..shuffle(_rng);
    final map = <String, String>{};
    for (var i = 0; i < widget.players.length; i++) {
      map[widget.players[i].id] = pool[i % pool.length];
    }
    setState(() {
      _assignments = map;
      _guessedPlayerIds.clear();
      _currentPlayerIndex = 0;
      _phase = _WhoAmIPhase.pass;
    });
  }

  Future<void> _confirmExit() async {
    final exit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Who Am I?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (exit == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    switch (_phase) {
      case _WhoAmIPhase.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case _WhoAmIPhase.error:
        return Scaffold(
          appBar: AppBar(title: const Text('WHO AM I')),
          body: Center(child: Text(_error ?? 'Gagal memuat karakter.')),
        );
      case _WhoAmIPhase.pass:
        return PassScreen(
          gameTitle: 'Who Am I',
          playerName: widget.players[_currentPlayerIndex].name,
          playerIndex: _currentPlayerIndex,
          totalPlayers: widget.players.length,
          accentColor: AppTheme.civilian,
          onExitRequested: _confirmExit,
          onReady: () => setState(() => _phase = _WhoAmIPhase.reveal),
        );
      case _WhoAmIPhase.reveal:
        final currentPlayer = widget.players[_currentPlayerIndex];
        final isLast = _currentPlayerIndex == widget.players.length - 1;
        return HoldToReveal(
          key: ValueKey('wai_$_currentPlayerIndex'),
          gameTitle: 'Who Am I',
          playerName: currentPlayer.name,
          playerIndex: _currentPlayerIndex,
          totalPlayers: widget.players.length,
          isLastPlayer: isLast,
          accentColor: AppTheme.civilian,
          onExitRequested: _confirmExit,
          revealedContent: Column(
            children: [
              Text(
                'IDENTITAS PEMAIN LAIN',
                style: AppTheme.mono(
                  size: 12,
                  color: AppTheme.civilian,
                  letterSpacing: 1.3,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  itemCount: widget.players.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final p = widget.players[idx];
                    final isSelf = p.id == currentPlayer.id;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelf
                            ? AppTheme.civilianBg
                            : AppTheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelf ? AppTheme.civilian : AppTheme.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              isSelf ? '${p.name} (Kamu)' : p.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Text(
                            isSelf ? '???' : (_assignments[p.id] ?? '-'),
                            style: AppTheme.mono(
                              size: 13,
                              color: isSelf
                                  ? AppTheme.civilian
                                  : AppTheme.textPrimary,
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
          onDone: () {
            if (isLast) {
              setState(() => _phase = _WhoAmIPhase.play);
            } else {
              setState(() {
                _currentPlayerIndex++;
                _phase = _WhoAmIPhase.pass;
              });
            }
          },
        );
      case _WhoAmIPhase.play:
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('WHO AM I • TANYA JAWAB'),
            actions: [
              IconButton(icon: const Icon(Icons.close), onPressed: _confirmExit),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CountdownTimer(
                    initialMinutes: widget.discussionMinutes,
                    accentColor: AppTheme.civilian,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Centang pemain yang sudah berhasil menebak karakter dirinya untuk membuka identitas aslinya:',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      itemCount: widget.players.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final p = widget.players[idx];
                        final solved = _guessedPlayerIds.contains(p.id);
                        return CheckboxListTile(
                          value: solved,
                          tileColor: AppTheme.surface,
                          activeColor: AppTheme.success,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: solved ? AppTheme.success : AppTheme.border,
                            ),
                          ),
                          title: Text(
                            p.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            solved
                                ? 'Karakter: ${_assignments[p.id]}'
                                : 'Masih menebak...',
                            style: TextStyle(
                              color: solved
                                  ? AppTheme.success
                                  : AppTheme.textMuted,
                            ),
                          ),
                          onChanged: (val) {
                            setState(() {
                              if (val == true) {
                                _guessedPlayerIds.add(p.id);
                              } else {
                                _guessedPlayerIds.remove(p.id);
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: _startRound,
                    child: const Text('Main Ronde Baru'),
                  ),
                ],
              ),
            ),
          ),
        );
    }
  }
}
