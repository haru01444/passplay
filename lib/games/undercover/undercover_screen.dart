import 'package:material_ui/material_ui.dart';
import '../../core/models/custom_word_pack.dart';
import '../../core/models/player.dart';
import '../../core/models/undercover_word.dart';
import '../../core/theme/app_theme.dart';
import '../../data/json_loader.dart';
import '../../data/local_storage.dart';
import '../../shared_widgets/countdown_timer.dart';
import '../../shared_widgets/hold_to_reveal.dart';
import '../../shared_widgets/pass_screen.dart';
import 'undercover_logic.dart';

enum _UndercoverPhase {
  loading,
  error,
  pass,
  reveal,
  discussion,
  voting,
  result,
}

class UndercoverScreen extends StatefulWidget {
  const UndercoverScreen({
    super.key,
    required this.players,
    required this.undercoverCount,
    required this.mrWhiteCount,
    required this.discussionMinutes,
    this.customPack,
  });

  final List<Player> players;
  final int undercoverCount;
  final int mrWhiteCount;
  final int discussionMinutes;
  final CustomWordPack? customPack;

  @override
  State<UndercoverScreen> createState() => _UndercoverScreenState();
}

class _UndercoverScreenState extends State<UndercoverScreen> {
  _UndercoverPhase _phase = _UndercoverPhase.loading;
  String? _errorMessage;
  List<UndercoverWord> _wordBank = const [];
  Set<String> _usedWordIds = <String>{};

  late UndercoverRoundSetup _round;
  int _currentPlayerIndex = 0;
  int _roundNumber = 1;
  UndercoverWinner? _winner;
  bool _mrWhiteGuessedCorrectly = false;
  bool _scoreRecorded = false;

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  Future<void> _initGame() async {
    try {
      final customWords = widget.customPack?.words;
      final words = (customWords != null && customWords.isNotEmpty)
          ? customWords
          : await JsonLoader.loadUndercoverWords();
      final usedIds = await LocalStorage.loadUsedUndercoverIds();
      if (!mounted) return;
      _wordBank = words;
      _usedWordIds = usedIds;
      _startNewRound();
    } on AssetLoadException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _phase = _UndercoverPhase.error;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Terjadi kesalahan saat memulai game: $e';
        _phase = _UndercoverPhase.error;
      });
    }
  }

  void _startNewRound() {
    final allIds = _wordBank.map((w) => w.id).toSet();
    final remaining = allIds.difference(_usedWordIds);
    if (remaining.isEmpty) {
      _usedWordIds.removeAll(allIds);
    }

    final setup = UndercoverLogic.createRound(
      players: widget.players,
      wordBank: _wordBank,
      undercoverCount: widget.undercoverCount,
      mrWhiteCount: widget.mrWhiteCount,
      excludeWordIds: _usedWordIds,
    );
    _usedWordIds.add(setup.wordPair.id);
    LocalStorage.saveUsedUndercoverIds(_usedWordIds);

    setState(() {
      _round = setup;
      _currentPlayerIndex = 0;
      _roundNumber = 1;
      _winner = null;
      _mrWhiteGuessedCorrectly = false;
      _scoreRecorded = false;
      _phase = _UndercoverPhase.pass;
    });
  }

  void _recordWinnerScore(UndercoverWinner winner) {
    if (_scoreRecorded) return;
    _scoreRecorded = true;
    final delta = UndercoverLogic.calculateScoreDelta(_round, winner);
    LocalStorage.addPoints(delta);
  }

  Future<void> _confirmExit() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari ronde?'),
        content: const Text(
          'Progres ronde Undercover saat ini akan hilang.',
        ),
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

  Future<void> _confirmEliminate(UndercoverPlayerState target) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Eliminasi ${target.player.name}?'),
        content: const Text(
          'Peran pemain ini akan langsung dibuka kepada semua pemain.',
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
            child: const Text('Eliminasi'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      target.isEliminated = true;
    });

    // Jika Mr. White tereliminasi, beri kesempatan menebak kata Warga!
    if (target.role == UndercoverRole.mrWhite) {
      final guessedRight = await _showMrWhiteGuessDialog(target.player.name);
      if (!mounted) return;
      if (guessedRight) {
        _recordWinnerScore(UndercoverWinner.mrWhite);
        setState(() {
          _mrWhiteGuessedCorrectly = true;
          _winner = UndercoverWinner.mrWhite;
          _phase = _UndercoverPhase.result;
        });
        return;
      }
    } else {
      await _showRoleRevealDialog(target);
      if (!mounted) return;
    }

    final winner = UndercoverLogic.checkWinner(_round.playerStates);
    if (winner != null) {
      _recordWinnerScore(winner);
      setState(() {
        _winner = winner;
        _phase = _UndercoverPhase.result;
      });
    } else {
      setState(() {
        _roundNumber++;
        _round = UndercoverRoundSetup(
          wordPair: _round.wordPair,
          playerStates: _round.playerStates,
          speakingOrder:
              UndercoverLogic.buildSpeakingOrder(_round.playerStates),
          civilianWord: _round.civilianWord,
          undercoverWord: _round.undercoverWord,
        );
        _phase = _UndercoverPhase.discussion;
      });
    }
  }

  Future<void> _showRoleRevealDialog(UndercoverPlayerState target) {
    final roleColor = _roleColor(target.role);
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(target.player.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Ternyata dia adalah...',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              decoration: BoxDecoration(
                color: roleColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: roleColor),
              ),
              child: Text(
                target.role.label,
                textAlign: TextAlign.center,
                style: AppTheme.mono(
                  size: 22,
                  weight: FontWeight.w800,
                  color: roleColor,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 46),
            ),
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );
  }

  Future<bool> _showMrWhiteGuessDialog(String playerName) async {
    final controller = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text('$playerName adalah MR. WHITE!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kesempatan terakhir! Jika berhasil menebak kata milik Warga, Mr. White langsung menang.',
              style: TextStyle(color: AppTheme.textSecondary, height: 1.35),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: 'Tulis tebakan kata Warga...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Lewati'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.mrWhite,
              foregroundColor: AppTheme.background,
              minimumSize: const Size(120, 42),
            ),
            onPressed: () {
              final correct = UndercoverLogic.isMrWhiteGuessCorrect(
                controller.text,
                _round.civilianWord,
              );
              Navigator.of(ctx).pop(correct);
            },
            child: const Text('Tebak'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (result == false && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tebakan Mr. White meleset! Permainan berlanjut.'),
        ),
      );
    }
    return result ?? false;
  }

  Color _roleColor(UndercoverRole role) {
    switch (role) {
      case UndercoverRole.civilian:
        return AppTheme.civilian;
      case UndercoverRole.undercover:
        return AppTheme.undercover;
      case UndercoverRole.mrWhite:
        return AppTheme.mrWhite;
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_phase) {
      case _UndercoverPhase.loading:
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      case _UndercoverPhase.error:
        return Scaffold(
          appBar: AppBar(title: const Text('UNDERCOVER')),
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
                  _errorMessage ?? 'Gagal memuat data game.',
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
      case _UndercoverPhase.pass:
        final current = _round.playerStates[_currentPlayerIndex];
        return PassScreen(
          gameTitle: 'Undercover',
          playerName: current.player.name,
          playerIndex: _currentPlayerIndex,
          totalPlayers: _round.playerStates.length,
          accentColor: AppTheme.undercover,
          onExitRequested: _confirmExit,
          onReady: () => setState(() => _phase = _UndercoverPhase.reveal),
        );
      case _UndercoverPhase.reveal:
        final current = _round.playerStates[_currentPlayerIndex];
        final isLast = _currentPlayerIndex == _round.playerStates.length - 1;
        return HoldToReveal(
          key: ValueKey('uc_reveal_${_round.wordPair.id}_$_currentPlayerIndex'),
          gameTitle: 'Undercover',
          playerName: current.player.name,
          playerIndex: _currentPlayerIndex,
          totalPlayers: _round.playerStates.length,
          isLastPlayer: isLast,
          // Warna luar dibuat seragam agar tidak membocorkan peran sebelum ditahan.
          accentColor: AppTheme.undercover,
          onExitRequested: _confirmExit,
          revealedContent: _UndercoverRevealContent(state: current),
          onDone: () {
            if (isLast) {
              setState(() => _phase = _UndercoverPhase.discussion);
            } else {
              setState(() {
                _currentPlayerIndex++;
                _phase = _UndercoverPhase.pass;
              });
            }
          },
        );
      case _UndercoverPhase.discussion:
        return _buildDiscussionView();
      case _UndercoverPhase.voting:
        return _buildVotingView();
      case _UndercoverPhase.result:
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
            'UNDERCOVER • RONDE $_roundNumber',
            style: AppTheme.mono(
              size: 14,
              weight: FontWeight.w700,
              color: AppTheme.undercover,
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
                  key: ValueKey('uc_timer_$_roundNumber'),
                  initialMinutes: widget.discussionMinutes,
                  accentColor: AppTheme.undercover,
                ),
                const SizedBox(height: 20),
                Text(
                  'URUTAN BICARA (ACAK)',
                  style: AppTheme.mono(
                    size: 12,
                    weight: FontWeight.w700,
                    color: AppTheme.textMuted,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.separated(
                    itemCount: _round.speakingOrder.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final player = _round.speakingOrder[index];
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: index == 0
                                ? AppTheme.undercover.withValues(alpha: 0.6)
                                : AppTheme.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: index == 0
                                    ? AppTheme.undercoverBg
                                    : AppTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${index + 1}',
                                style: AppTheme.mono(
                                  size: 12,
                                  color: index == 0
                                      ? AppTheme.undercover
                                      : AppTheme.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                player.name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (index == 0)
                              Text(
                                'MULAI DULU',
                                style: AppTheme.mono(
                                  size: 10,
                                  color: AppTheme.undercover,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.undercover,
                    foregroundColor: AppTheme.background,
                  ),
                  onPressed: () =>
                      setState(() => _phase = _UndercoverPhase.voting),
                  icon: const Icon(Icons.how_to_vote_rounded),
                  label: const Text('Masuk ke Voting'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVotingView() {
    final activePlayers =
        _round.playerStates.where((s) => !s.isEliminated).toList();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          setState(() => _phase = _UndercoverPhase.discussion);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () =>
                setState(() => _phase = _UndercoverPhase.discussion),
          ),
          title: Text(
            'VOTING ELIMINASI',
            style: AppTheme.mono(
              size: 15,
              weight: FontWeight.w700,
              color: AppTheme.danger,
              letterSpacing: 1.2,
            ),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih satu pemain yang paling dicurigai untuk dieliminasi pada ronde ini.',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: ListView.separated(
                    itemCount: activePlayers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final state = activePlayers[index];
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _confirmEliminate(state),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.person_outline_rounded,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  state.player.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.danger.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'PILIH',
                                  style: AppTheme.mono(
                                    size: 11,
                                    color: AppTheme.danger,
                                  ),
                                ),
                              ),
                            ],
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
      ),
    );
  }

  Widget _buildResultView() {
    final winnerColor = switch (_winner) {
      UndercoverWinner.civilian => AppTheme.civilian,
      UndercoverWinner.undercover => AppTheme.undercover,
      UndercoverWinner.mrWhite => AppTheme.mrWhite,
      null => AppTheme.civilian,
    };

    final winnerTitle = switch (_winner) {
      UndercoverWinner.civilian => 'WARGA MENANG!',
      UndercoverWinner.undercover => 'UNDERCOVER MENANG!',
      UndercoverWinner.mrWhite => 'MR. WHITE MENANG!',
      null => 'RONDE SELESAI',
    };

    final winnerSubtitle = _mrWhiteGuessedCorrectly
        ? 'Mr. White berhasil menebak kata rahasia milik Warga.'
        : switch (_winner) {
            UndercoverWinner.civilian =>
              'Semua penyusup berhasil ditemukan dan dieliminasi.',
            UndercoverWinner.undercover =>
              'Undercover berhasil menyamai jumlah Warga.',
            UndercoverWinner.mrWhite =>
              'Mr. White bertahan hingga akhir permainan.',
            null => '',
          };

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          'HASIL AKHIR',
          style: AppTheme.mono(
            size: 15,
            weight: FontWeight.w700,
            color: AppTheme.textSecondary,
            letterSpacing: 1.4,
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
                        size: 24,
                        weight: FontWeight.w800,
                        color: winnerColor,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      winnerSubtitle,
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
                    child: _WordRevealBox(
                      label: 'KATA WARGA',
                      word: _round.civilianWord,
                      color: AppTheme.civilian,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _WordRevealBox(
                      label: 'KATA UNDERCOVER',
                      word: _round.undercoverWord,
                      color: AppTheme.undercover,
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
                  itemCount: _round.playerStates.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final s = _round.playerStates[index];
                    final c = _roleColor(s.role);
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: c.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              s.player.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: s.isEliminated
                                    ? AppTheme.textMuted
                                    : AppTheme.textPrimary,
                                decoration: s.isEliminated
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: c.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              s.role.label,
                              style: AppTheme.mono(size: 11, color: c),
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
                  backgroundColor: AppTheme.undercover,
                  foregroundColor: AppTheme.background,
                ),
                onPressed: _startNewRound,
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

class _UndercoverRevealContent extends StatelessWidget {
  const _UndercoverRevealContent({required this.state});

  final UndercoverPlayerState state;

  @override
  Widget build(BuildContext context) {
    final isMrWhite = state.role == UndercoverRole.mrWhite;
    // Sengaja tidak menampilkan label "Warga" vs "Undercover" kepada pemain biasa
    // sesuai aturan klasik Undercover agar pemain menebak sendiri dari diskusi.
    final accent = isMrWhite ? AppTheme.mrWhite : AppTheme.civilian;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          isMrWhite ? Icons.help_outline_rounded : Icons.key_rounded,
          size: 56,
          color: accent,
        ),
        const SizedBox(height: 18),
        Text(
          isMrWhite ? 'PERAN KAMU' : 'KATA RAHASIAMU',
          style: AppTheme.mono(
            size: 12,
            weight: FontWeight.w700,
            color: AppTheme.textSecondary,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          isMrWhite ? 'MR. WHITE' : (state.word ?? '-'),
          textAlign: TextAlign.center,
          style: AppTheme.mono(
            size: 32,
            weight: FontWeight.w800,
            color: accent,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          isMrWhite
              ? 'Kamu tidak memiliki kata rahasia.\nDengarkan pemain lain dan berpura-puralah tahu!'
              : 'Hafalkan kata ini dan beri petunjuk tanpa terlalu jelas.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _WordRevealBox extends StatelessWidget {
  const _WordRevealBox({
    required this.label,
    required this.word,
    required this.color,
  });

  final String label;
  final String word;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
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
            word,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
