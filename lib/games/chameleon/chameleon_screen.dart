import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../core/models/game_pack_models.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../data/json_loader.dart';
import '../../data/local_storage.dart';
import '../../shared_widgets/countdown_timer.dart';
import '../../shared_widgets/hold_to_reveal.dart';
import '../../shared_widgets/pass_screen.dart';

enum _ChameleonPhase {
  loading,
  error,
  pass,
  reveal,
  discussion,
  vote,
  guessWord,
  result,
}

class ChameleonScreen extends StatefulWidget {
  const ChameleonScreen({
    super.key,
    required this.players,
    required this.discussionMinutes,
  });

  final List<Player> players;
  final int discussionMinutes;

  @override
  State<ChameleonScreen> createState() => _ChameleonScreenState();
}

class _ChameleonScreenState extends State<ChameleonScreen> {
  final Random _rng = Random();
  _ChameleonPhase _phase = _ChameleonPhase.loading;
  String? _error;
  List<ChameleonGrid> _grids = const [];

  late ChameleonGrid _grid;
  late int _secretIndex;
  late int _chameleonIndex;
  int _currentPlayerIndex = 0;
  bool _chameleonWon = false;
  String _resultMessage = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final grids = await JsonLoader.loadChameleonGrids();
      if (!mounted) return;
      _grids = grids;
      _startRound();
    } on AssetLoadException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _phase = _ChameleonPhase.error;
      });
    }
  }

  void _startRound() {
    setState(() {
      _grid = _grids[_rng.nextInt(_grids.length)];
      _secretIndex = _rng.nextInt(16);
      _chameleonIndex = _rng.nextInt(widget.players.length);
      _currentPlayerIndex = 0;
      _chameleonWon = false;
      _resultMessage = '';
      _phase = _ChameleonPhase.pass;
    });
  }

  Future<void> _confirmExit() async {
    final exit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Chameleon?'),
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

  void _awardPoints(bool chameleonWon) {
    final delta = <String, int>{};
    for (var i = 0; i < widget.players.length; i++) {
      if (chameleonWon && i == _chameleonIndex) {
        delta[widget.players[i].id] = 2;
      } else if (!chameleonWon && i != _chameleonIndex) {
        delta[widget.players[i].id] = 1;
      }
    }
    LocalStorage.addPoints(delta);
  }

  void _onVotePlayer(int index) {
    final accused = widget.players[index];
    if (index == _chameleonIndex) {
      setState(() => _phase = _ChameleonPhase.guessWord);
    } else {
      _awardPoints(true);
      setState(() {
        _chameleonWon = true;
        _resultMessage =
            'Salah tuduh! ${accused.name} bukan Chameleon.\nChameleon lolos dan menang!';
        _phase = _ChameleonPhase.result;
      });
    }
  }

  void _onChameleonGuess(int wordIndex) {
    final guessedWord = _grid.words[wordIndex];
    final correct = wordIndex == _secretIndex;
    _awardPoints(correct);
    setState(() {
      _chameleonWon = correct;
      _resultMessage = correct
          ? 'Chameleon tertangkap tapi berhasil menebak "$guessedWord" dengan tepat!'
          : 'Chameleon menebak "$guessedWord", padahal kata rahasianya salah!';
      _phase = _ChameleonPhase.result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final secretCoord = ChameleonGrid.coordinateFor(_secretIndex);
    final secretWord = _grid.words.isNotEmpty && _phase != _ChameleonPhase.loading
        ? _grid.words[_secretIndex]
        : '';

    switch (_phase) {
      case _ChameleonPhase.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case _ChameleonPhase.error:
        return Scaffold(
          appBar: AppBar(title: const Text('CHAMELEON')),
          body: Center(child: Text(_error ?? 'Gagal memuat data.')),
        );
      case _ChameleonPhase.pass:
        return PassScreen(
          gameTitle: 'Chameleon',
          playerName: widget.players[_currentPlayerIndex].name,
          playerIndex: _currentPlayerIndex,
          totalPlayers: widget.players.length,
          accentColor: AppTheme.spy,
          onExitRequested: _confirmExit,
          onReady: () => setState(() => _phase = _ChameleonPhase.reveal),
        );
      case _ChameleonPhase.reveal:
        final isChameleon = _currentPlayerIndex == _chameleonIndex;
        final isLast = _currentPlayerIndex == widget.players.length - 1;
        return HoldToReveal(
          key: ValueKey('ch_${_grid.id}_$_currentPlayerIndex'),
          gameTitle: 'Chameleon',
          playerName: widget.players[_currentPlayerIndex].name,
          playerIndex: _currentPlayerIndex,
          totalPlayers: widget.players.length,
          isLastPlayer: isLast,
          accentColor: AppTheme.spy,
          onExitRequested: _confirmExit,
          revealedContent: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'TOPIK: ${_grid.topic.toUpperCase()}',
                style: AppTheme.mono(
                  size: 12,
                  color: AppTheme.textSecondary,
                  letterSpacing: 1.3,
                ),
              ),
              const SizedBox(height: 16),
              if (isChameleon) ...[
                const Icon(Icons.visibility_off_rounded,
                    size: 56, color: AppTheme.spy),
                const SizedBox(height: 12),
                Text(
                  'KAMU CHAMELEON',
                  textAlign: TextAlign.center,
                  style: AppTheme.mono(
                    size: 24,
                    weight: FontWeight.w800,
                    color: AppTheme.spy,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Kamu tidak tahu kata rahasianya.\nPura-puralah tahu saat menyebut 1 kata petunjuk!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textSecondary, height: 1.4),
                ),
              ] else ...[
                Text(
                  secretCoord,
                  style: AppTheme.mono(
                    size: 36,
                    weight: FontWeight.w800,
                    color: AppTheme.civilian,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  secretWord,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Beri 1 kata petunjuk yang tidak terlalu jelas.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ],
            ],
          ),
          onDone: () {
            if (isLast) {
              setState(() => _phase = _ChameleonPhase.discussion);
            } else {
              setState(() {
                _currentPlayerIndex++;
                _phase = _ChameleonPhase.pass;
              });
            }
          },
        );
      case _ChameleonPhase.discussion:
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text(
              'CHAMELEON • ${_grid.topic.toUpperCase()}',
              style: AppTheme.mono(size: 14, color: AppTheme.spy),
            ),
            actions: [
              IconButton(icon: const Icon(Icons.close), onPressed: _confirmExit),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                children: [
                  CountdownTimer(
                    initialMinutes: widget.discussionMinutes,
                    accentColor: AppTheme.spy,
                  ),
                  const SizedBox(height: 16),
                  Expanded(child: _buildGrid(onTapWord: null)),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.spy,
                      foregroundColor: AppTheme.background,
                    ),
                    onPressed: () => setState(() => _phase = _ChameleonPhase.vote),
                    icon: const Icon(Icons.how_to_vote_rounded),
                    label: const Text('Voting Chameleon'),
                  ),
                ],
              ),
            ),
          ),
        );
      case _ChameleonPhase.vote:
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () =>
                  setState(() => _phase = _ChameleonPhase.discussion),
            ),
            title: const Text('TUDUH CHAMELEON'),
          ),
          body: SafeArea(
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: widget.players.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, index) {
                final p = widget.players[index];
                return ListTile(
                  tileColor: AppTheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppTheme.border),
                  ),
                  title: Text(
                    p.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: Text(
                    'PILIH',
                    style: AppTheme.mono(size: 12, color: AppTheme.spy),
                  ),
                  onTap: () => _onVotePlayer(index),
                );
              },
            ),
          ),
        );
      case _ChameleonPhase.guessWord:
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('TEBAKAN TERAKHIR'),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.players[_chameleonIndex].name} adalah Chameleon!',
                    style: AppTheme.mono(
                      size: 16,
                      weight: FontWeight.w800,
                      color: AppTheme.spy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Kesempatan terakhir: ketuk kata rahasia di grid 4x4 di bawah untuk mencuri kemenangan!',
                    style: TextStyle(color: AppTheme.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 18),
                  Expanded(child: _buildGrid(onTapWord: _onChameleonGuess)),
                ],
              ),
            ),
          ),
        );
      case _ChameleonPhase.result:
        final color = _chameleonWon ? AppTheme.spy : AppTheme.civilian;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('HASIL CHAMELEON'),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: color, width: 1.5),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _chameleonWon
                              ? 'CHAMELEON MENANG!'
                              : 'WARGA MENANG!',
                          style: AppTheme.mono(
                            size: 22,
                            weight: FontWeight.w800,
                            color: color,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _resultMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    tileColor: AppTheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppTheme.spy),
                    ),
                    title: const Text('Chameleon'),
                    trailing: Text(
                      widget.players[_chameleonIndex].name,
                      style: AppTheme.mono(size: 14, color: AppTheme.spy),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    tileColor: AppTheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppTheme.civilian),
                    ),
                    title: const Text('Kata Rahasia'),
                    trailing: Text(
                      '$secretCoord • $secretWord',
                      style: AppTheme.mono(size: 14, color: AppTheme.civilian),
                    ),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.spy,
                      foregroundColor: AppTheme.background,
                    ),
                    onPressed: _startRound,
                    child: const Text('Main Ronde Baru'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Kembali ke Beranda'),
                  ),
                ],
              ),
            ),
          ),
        );
    }
  }

  Widget _buildGrid({required ValueChanged<int>? onTapWord}) {
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 0.95,
      ),
      itemCount: 16,
      itemBuilder: (_, index) {
        final coord = ChameleonGrid.coordinateFor(index);
        final word = _grid.words[index];
        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTapWord != null ? () => onTapWord(index) : null,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: onTapWord != null
                  ? AppTheme.surfaceElevated
                  : AppTheme.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: onTapWord != null
                    ? AppTheme.spy.withValues(alpha: 0.45)
                    : AppTheme.border,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  coord,
                  style: AppTheme.mono(
                    size: 10,
                    color: AppTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  word,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
