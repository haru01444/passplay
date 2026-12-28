import 'package:material_ui/material_ui.dart';
import '../../core/models/player.dart';
import '../../core/models/spyfall_location.dart';
import '../../core/theme/app_theme.dart';
import '../../data/json_loader.dart';
import '../../data/local_storage.dart';
import '../../shared_widgets/countdown_timer.dart';
import '../../shared_widgets/hold_to_reveal.dart';
import '../../shared_widgets/pass_screen.dart';
import 'spyfall_logic.dart';

enum _SpyfallPhase {
  loading,
  error,
  pass,
  reveal,
  discussion,
  result,
}

class SpyfallScreen extends StatefulWidget {
  const SpyfallScreen({
    super.key,
    required this.players,
    required this.discussionMinutes,
  });

  final List<Player> players;
  final int discussionMinutes;

  @override
  State<SpyfallScreen> createState() => _SpyfallScreenState();
}

class _SpyfallScreenState extends State<SpyfallScreen> {
  _SpyfallPhase _phase = _SpyfallPhase.loading;
  String? _errorMessage;
  List<SpyfallLocation> _locations = const [];
  Set<String> _usedLocationIds = <String>{};

  late SpyfallRoundSetup _round;
  int _currentPlayerIndex = 0;
  SpyfallWinner? _winner;
  String _resultReason = '';
  bool _scoreRecorded = false;

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  Future<void> _initGame() async {
    try {
      final locations = await JsonLoader.loadSpyfallLocations();
      final usedIds = await LocalStorage.loadUsedSpyfallIds();
      if (!mounted) return;
      _locations = locations;
      _usedLocationIds = usedIds;
      _startNewRound();
    } on AssetLoadException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _phase = _SpyfallPhase.error;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Terjadi kesalahan saat memulai Spyfall: $e';
        _phase = _SpyfallPhase.error;
      });
    }
  }

  void _startNewRound() {
    final allIds = _locations.map((l) => l.id).toSet();
    final remaining = allIds.difference(_usedLocationIds);
    if (remaining.isEmpty) {
      _usedLocationIds.removeAll(allIds);
    }

    final setup = SpyfallLogic.createRound(
      players: widget.players,
      locations: _locations,
      excludeLocationIds: _usedLocationIds,
    );
    _usedLocationIds.add(setup.location.id);
    LocalStorage.saveUsedSpyfallIds(_usedLocationIds);

    setState(() {
      _round = setup;
      _currentPlayerIndex = 0;
      _winner = null;
      _resultReason = '';
      _scoreRecorded = false;
      _phase = _SpyfallPhase.pass;
    });
  }

  void _recordWinnerScore(SpyfallWinner winner) {
    if (_scoreRecorded) return;
    _scoreRecorded = true;
    final delta = SpyfallLogic.calculateScoreDelta(_round, winner);
    LocalStorage.addPoints(delta);
  }

  Future<void> _confirmExit() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari ronde?'),
        content: const Text('Progres ronde Spyfall saat ini akan hilang.'),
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
    if (shouldExit == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _openAccuseSpySheet() async {
    final chosen = await showModalBottomSheet<Player>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TUDUH MATA-MATA',
                  style: AppTheme.mono(
                    size: 16,
                    weight: FontWeight.w700,
                    color: AppTheme.spy,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Sepakati bersama siapa yang dicurigai sebagai Mata-mata.',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: widget.players.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final p = widget.players[index];
                      return ListTile(
                        tileColor: AppTheme.surfaceElevated,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: AppTheme.border),
                        ),
                        title: Text(
                          p.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: AppTheme.spy,
                        ),
                        onTap: () => Navigator.of(ctx).pop(p),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (chosen == null || !mounted) return;
    final caughtSpy = chosen.id == _round.spyPlayer.id;
    final winner = caughtSpy ? SpyfallWinner.locals : SpyfallWinner.spy;
    _recordWinnerScore(winner);
    setState(() {
      _winner = winner;
      _resultReason = caughtSpy
          ? 'Berhasil! ${chosen.name} memang Mata-mata yang menyusup.'
          : 'Salah tuduh! ${chosen.name} bukan Mata-mata.';
      _phase = _SpyfallPhase.result;
    });
  }

  Future<void> _openSpyGuessSheet() async {
    final chosen = await showModalBottomSheet<SpyfallLocation>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.72,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MATA-MATA TEBAK LOKASI',
                    style: AppTheme.mono(
                      size: 16,
                      weight: FontWeight.w700,
                      color: AppTheme.spy,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Pilih lokasi yang ditebak oleh Mata-mata untuk langsung membuka hasil ronde.',
                    style:
                        TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 2.5,
                      ),
                      itemCount: _locations.length,
                      itemBuilder: (_, index) {
                        final loc = _locations[index];
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.of(ctx).pop(loc),
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceElevated,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: Text(
                              loc.name,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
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
      },
    );

    if (chosen == null || !mounted) return;
    final correct = chosen.id == _round.location.id;
    final winner = correct ? SpyfallWinner.spy : SpyfallWinner.locals;
    _recordWinnerScore(winner);
    setState(() {
      _winner = winner;
      _resultReason = correct
          ? 'Mata-mata berhasil menebak lokasi "${chosen.name}" dengan tepat!'
          : 'Mata-mata menebak "${chosen.name}", padahal lokasinya salah!';
      _phase = _SpyfallPhase.result;
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (_phase) {
      case _SpyfallPhase.loading:
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      case _SpyfallPhase.error:
        return Scaffold(
          appBar: AppBar(title: const Text('SPYFALL')),
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: AppTheme.danger,
                ),
                const SizedBox(height: 16),
                Text(
                  _errorMessage ?? 'Gagal memuat data lokasi Spyfall.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Kembali'),
                ),
              ],
            ),
          ),
        );
      case _SpyfallPhase.pass:
        final current = _round.assignments[_currentPlayerIndex];
        return PassScreen(
          gameTitle: 'Spyfall',
          playerName: current.player.name,
          playerIndex: _currentPlayerIndex,
          totalPlayers: _round.assignments.length,
          accentColor: AppTheme.spy,
          onExitRequested: _confirmExit,
          onReady: () => setState(() => _phase = _SpyfallPhase.reveal),
        );
      case _SpyfallPhase.reveal:
        final current = _round.assignments[_currentPlayerIndex];
        final isLast = _currentPlayerIndex == _round.assignments.length - 1;
        return HoldToReveal(
          key: ValueKey('sf_reveal_${_round.location.id}_$_currentPlayerIndex'),
          gameTitle: 'Spyfall',
          playerName: current.player.name,
          playerIndex: _currentPlayerIndex,
          totalPlayers: _round.assignments.length,
          isLastPlayer: isLast,
          accentColor: AppTheme.spy,
          onExitRequested: _confirmExit,
          revealedContent: _SpyfallRevealContent(assignment: current),
          onDone: () {
            if (isLast) {
              setState(() => _phase = _SpyfallPhase.discussion);
            } else {
              setState(() {
                _currentPlayerIndex++;
                _phase = _SpyfallPhase.pass;
              });
            }
          },
        );
      case _SpyfallPhase.discussion:
        return _buildDiscussionView();
      case _SpyfallPhase.result:
        return _buildResultView();
    }
  }

  Widget _buildDiscussionView() {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(
            'SPYFALL • TANYA JAWAB',
            style: AppTheme.mono(
              size: 14,
              weight: FontWeight.w700,
              color: AppTheme.spy,
              letterSpacing: 1.2,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.close, color: AppTheme.textMuted),
              onPressed: _confirmExit,
            ),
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
                  accentColor: AppTheme.spy,
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.spyBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.spy.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.record_voice_over_rounded,
                        color: AppTheme.spy,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${_round.startingPlayer.name} mulai bertanya pertama.',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'DAFTAR KEMUNGKINAN LOKASI (${_locations.length})',
                  style: AppTheme.mono(
                    size: 11,
                    weight: FontWeight.w700,
                    color: AppTheme.textMuted,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 2.8,
                    ),
                    itemCount: _locations.length,
                    itemBuilder: (_, index) {
                      final loc = _locations[index];
                      return Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Text(
                          loc.name,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.spy,
                          foregroundColor: AppTheme.background,
                          minimumSize: const Size(0, 52),
                        ),
                        onPressed: _openAccuseSpySheet,
                        icon: const Icon(Icons.gavel_rounded, size: 18),
                        label: const Text('Tuduh Spy'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.spy),
                          foregroundColor: AppTheme.spy,
                          minimumSize: const Size(0, 52),
                        ),
                        onPressed: _openSpyGuessSheet,
                        icon: const Icon(Icons.pin_drop_rounded, size: 18),
                        label: const Text('Tebak Lokasi'),
                      ),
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

  Widget _buildResultView() {
    final spyWon = _winner == SpyfallWinner.spy;
    final winnerColor = spyWon ? AppTheme.spy : AppTheme.civilian;
    final winnerTitle = spyWon ? 'MATA-MATA MENANG!' : 'WARGA LOKAL MENANG!';

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          'HASIL RONDE SPYFALL',
          style: AppTheme.mono(
            size: 14,
            weight: FontWeight.w700,
            color: AppTheme.textSecondary,
            letterSpacing: 1.3,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: winnerColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: winnerColor, width: 1.5),
                ),
                child: Column(
                  children: [
                    Text(
                      winnerTitle,
                      textAlign: TextAlign.center,
                      style: AppTheme.mono(
                        size: 22,
                        weight: FontWeight.w800,
                        color: winnerColor,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _resultReason,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _InfoRevealCard(
                      label: 'LOKASI RAHASIA',
                      value: _round.location.name,
                      color: AppTheme.civilian,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _InfoRevealCard(
                      label: 'MATA-MATA',
                      value: _round.spyPlayer.name,
                      color: AppTheme.spy,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'PERAN SEMUA PEMAIN',
                  style: AppTheme.mono(
                    size: 12,
                    weight: FontWeight.w700,
                    color: AppTheme.textMuted,
                    letterSpacing: 1.3,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.separated(
                  itemCount: _round.assignments.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, index) {
                    final a = _round.assignments[index];
                    final c = a.isSpy ? AppTheme.spy : AppTheme.civilian;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: c.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              a.player.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            a.isSpy ? 'MATA-MATA' : (a.roleName ?? '-'),
                            style: AppTheme.mono(
                              size: 12,
                              color: c,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.spy,
                  foregroundColor: AppTheme.background,
                ),
                onPressed: _startNewRound,
                child: const Text('Main Lagi'),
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

class _SpyfallRevealContent extends StatelessWidget {
  const _SpyfallRevealContent({required this.assignment});

  final SpyfallPlayerAssignment assignment;

  @override
  Widget build(BuildContext context) {
    if (assignment.isSpy) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.visibility_rounded,
            size: 62,
            color: AppTheme.spy,
          ),
          const SizedBox(height: 18),
          Text(
            'KAMU ADALAH',
            style: AppTheme.mono(
              size: 12,
              weight: FontWeight.w700,
              color: AppTheme.textSecondary,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'MATA-MATA',
            textAlign: TextAlign.center,
            style: AppTheme.mono(
              size: 30,
              weight: FontWeight.w800,
              color: AppTheme.spy,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Kamu tidak tahu lokasinya!\nDengarkan pertanyaan pemain lain, tetap tenang, dan tebak lokasinya.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.place_rounded,
          size: 56,
          color: AppTheme.civilian,
        ),
        const SizedBox(height: 16),
        Text(
          'LOKASI RAHASIA',
          style: AppTheme.mono(
            size: 12,
            weight: FontWeight.w700,
            color: AppTheme.textSecondary,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          assignment.locationName ?? '-',
          textAlign: TextAlign.center,
          style: AppTheme.mono(
            size: 26,
            weight: FontWeight.w800,
            color: AppTheme.civilian,
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.civilianBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppTheme.civilian.withValues(alpha: 0.4),
            ),
          ),
          child: Column(
            children: [
              Text(
                'PERAN KAMU',
                style: AppTheme.mono(
                  size: 10,
                  color: AppTheme.textSecondary,
                  letterSpacing: 1.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                assignment.roleName ?? '-',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoRevealCard extends StatelessWidget {
  const _InfoRevealCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: AppTheme.mono(
              size: 10,
              color: color,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
