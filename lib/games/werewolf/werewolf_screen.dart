import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../shared_widgets/countdown_timer.dart';
import '../../shared_widgets/hold_to_reveal.dart';
import '../../shared_widgets/pass_screen.dart';
import 'werewolf_logic.dart';

enum _WerewolfPhase {
  passReveal,
  reveal,
  nightIntro,
  nightWolf,
  nightSeer,
  nightDoctor,
  morning,
  discussion,
  vote,
  result,
}

class WerewolfScreen extends StatefulWidget {
  const WerewolfScreen({
    super.key,
    required this.players,
    required this.discussionMinutes,
  });

  final List<Player> players;
  final int discussionMinutes;

  @override
  State<WerewolfScreen> createState() => _WerewolfScreenState();
}

class _WerewolfScreenState extends State<WerewolfScreen> {
  final FlutterTts _tts = FlutterTts();
  bool _ttsEnabled = true;

  late List<WerewolfPlayerState> _states;
  _WerewolfPhase _phase = _WerewolfPhase.passReveal;
  int _revealIndex = 0;
  int _dayNumber = 1;

  WerewolfPlayerState? _wolfTarget;
  WerewolfPlayerState? _doctorTarget;
  WerewolfPlayerState? _killedLastNight;
  WerewolfWinner? _winner;

  @override
  void initState() {
    super.initState();
    _initTts();
    _startNewGame();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.48);
    } catch (_) {
      // TTS bersifat opsional.
    }
  }

  @override
  void dispose() {
    try {
      _tts.stop();
    } catch (_) {}
    super.dispose();
  }

  Future<void> _speak(String text) async {
    if (!_ttsEnabled) return;
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
  }

  void _startNewGame() {
    setState(() {
      _states = WerewolfLogic.assignRoles(widget.players);
      _revealIndex = 0;
      _dayNumber = 1;
      _wolfTarget = null;
      _doctorTarget = null;
      _killedLastNight = null;
      _winner = null;
      _phase = _WerewolfPhase.passReveal;
    });
  }

  Future<void> _confirmExit() async {
    final exit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Werewolf?'),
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

  void _goToNight() {
    _wolfTarget = null;
    _doctorTarget = null;
    setState(() => _phase = _WerewolfPhase.nightIntro);
    _speak('Malam ke $_dayNumber tiba. Semua pemain silakan tutup mata.');
  }

  void _goToSeerOrDoctor() {
    final hasAliveSeer =
        _states.any((s) => s.isAlive && s.role == WerewolfRole.seer);
    if (hasAliveSeer) {
      setState(() => _phase = _WerewolfPhase.nightSeer);
      _speak('Penerawang, silakan buka mata dan pilih satu pemain.');
    } else {
      _goToDoctorOrMorning();
    }
  }

  void _goToDoctorOrMorning() {
    final hasAliveDoctor =
        _states.any((s) => s.isAlive && s.role == WerewolfRole.doctor);
    if (hasAliveDoctor) {
      setState(() => _phase = _WerewolfPhase.nightDoctor);
      _speak('Dokter, silakan buka mata dan pilih pemain yang dilindungi.');
    } else {
      _resolveMorning();
    }
  }

  void _resolveMorning() {
    final killed = WerewolfLogic.resolveNightKill(
      wolfTarget: _wolfTarget,
      doctorTarget: _doctorTarget,
    );
    setState(() {
      _killedLastNight = killed;
      _phase = _WerewolfPhase.morning;
    });
    if (killed == null) {
      _speak('Pagi tiba! Tidak ada korban semalam.');
    } else {
      _speak('Pagi tiba! ${killed.player.name} telah dieliminasi semalam.');
    }
  }

  Future<void> _onSeerInspect(WerewolfPlayerState target) async {
    final isWolf = target.role == WerewolfRole.werewolf;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text('Hasil Terawang: ${target.player.name}'),
        content: Text(
          isWolf ? 'DIA ADALAH WEREWOLF!' : 'Dia BUKAN Werewolf.',
          style: AppTheme.mono(
            size: 16,
            weight: FontWeight.w800,
            color: isWolf ? AppTheme.undercover : AppTheme.civilian,
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup Mata & Lanjut'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    _goToDoctorOrMorning();
  }

  Future<void> _onVoteEliminate(WerewolfPlayerState target) async {
    setState(() => target.isAlive = false);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text('${target.player.name} Dieliminasi'),
        content: Text(
          'Perannya adalah:\n${target.role.label}',
          textAlign: TextAlign.center,
          style: AppTheme.mono(
            size: 16,
            weight: FontWeight.w800,
            color: target.role == WerewolfRole.werewolf
                ? AppTheme.undercover
                : AppTheme.civilian,
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    final winner = WerewolfLogic.checkWinner(_states);
    if (winner != null) {
      setState(() {
        _winner = winner;
        _phase = _WerewolfPhase.result;
      });
    } else {
      _dayNumber++;
      _goToNight();
    }
  }

  @override
  Widget build(BuildContext context) {
    final alive = _states.where((s) => s.isAlive).toList();

    switch (_phase) {
      case _WerewolfPhase.passReveal:
        return PassScreen(
          gameTitle: 'Werewolf',
          playerName: _states[_revealIndex].player.name,
          playerIndex: _revealIndex,
          totalPlayers: _states.length,
          accentColor: AppTheme.undercover,
          onExitRequested: _confirmExit,
          onReady: () => setState(() => _phase = _WerewolfPhase.reveal),
        );
      case _WerewolfPhase.reveal:
        final s = _states[_revealIndex];
        final isLast = _revealIndex == _states.length - 1;
        final roleColor = switch (s.role) {
          WerewolfRole.werewolf => AppTheme.undercover,
          WerewolfRole.seer => AppTheme.spy,
          WerewolfRole.doctor => AppTheme.success,
          WerewolfRole.villager => AppTheme.civilian,
        };
        return HoldToReveal(
          key: ValueKey('ww_$_revealIndex'),
          gameTitle: 'Werewolf',
          playerName: s.player.name,
          playerIndex: _revealIndex,
          totalPlayers: _states.length,
          isLastPlayer: isLast,
          accentColor: AppTheme.undercover,
          onExitRequested: _confirmExit,
          revealedContent: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'PERAN KAMU',
                style: AppTheme.mono(size: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 12),
              Text(
                s.role.label,
                textAlign: TextAlign.center,
                style: AppTheme.mono(
                  size: 24,
                  weight: FontWeight.w800,
                  color: roleColor,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                s.role.description,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textSecondary, height: 1.4),
              ),
            ],
          ),
          onDone: () {
            if (isLast) {
              _goToNight();
            } else {
              setState(() {
                _revealIndex++;
                _phase = _WerewolfPhase.passReveal;
              });
            }
          },
        );
      case _WerewolfPhase.nightIntro:
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text('MALAM KE-$_dayNumber'),
            actions: [
              IconButton(
                tooltip: 'Toggle suara TTS',
                icon: Icon(
                  _ttsEnabled
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  color: _ttsEnabled ? AppTheme.civilian : AppTheme.textMuted,
                ),
                onPressed: () => setState(() => _ttsEnabled = !_ttsEnabled),
              ),
              IconButton(icon: const Icon(Icons.close), onPressed: _confirmExit),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.nights_stay_rounded,
                    size: 72,
                    color: AppTheme.undercover,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'SEMUA TUTUP MATA',
                    style: AppTheme.mono(
                      size: 24,
                      weight: FontWeight.w800,
                      color: AppTheme.undercover,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Oper HP ke Werewolf untuk memulai fase malam.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.undercover,
                      foregroundColor: AppTheme.background,
                    ),
                    onPressed: () {
                      setState(() => _phase = _WerewolfPhase.nightWolf);
                      _speak('Werewolf, silakan buka mata dan pilih korban.');
                    },
                    child: const Text('Giliran Werewolf'),
                  ),
                ],
              ),
            ),
          ),
        );
      case _WerewolfPhase.nightWolf:
        return _buildNightPickList(
          title: 'WEREWOLF • PILIH KORBAN',
          subtitle: 'Pilih 1 pemain hidup untuk diserang malam ini.',
          accent: AppTheme.undercover,
          candidates: alive.where((s) => s.role != WerewolfRole.werewolf).toList(),
          onPick: (target) {
            _wolfTarget = target;
            _goToSeerOrDoctor();
          },
        );
      case _WerewolfPhase.nightSeer:
        return _buildNightPickList(
          title: 'SEER • TERAWANG PEMAIN',
          subtitle: 'Pilih 1 pemain untuk melihat apakah dia Werewolf.',
          accent: AppTheme.spy,
          candidates: alive.where((s) => s.role != WerewolfRole.seer).toList(),
          onPick: _onSeerInspect,
        );
      case _WerewolfPhase.nightDoctor:
        return _buildNightPickList(
          title: 'DOCTOR • LINDUNGI PEMAIN',
          subtitle: 'Pilih 1 pemain untuk dilindungi dari serangan Werewolf.',
          accent: AppTheme.success,
          candidates: alive,
          onPick: (target) {
            _doctorTarget = target;
            _resolveMorning();
          },
        );
      case _WerewolfPhase.morning:
        final winnerAfterNight = WerewolfLogic.checkWinner(_states);
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text('PAGI KE-$_dayNumber'),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _killedLastNight == null
                        ? Icons.wb_sunny_rounded
                        : Icons.dangerous_rounded,
                    size: 72,
                    color: _killedLastNight == null
                        ? AppTheme.spy
                        : AppTheme.danger,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _killedLastNight == null
                        ? 'TIDAK ADA KORBAN!'
                        : '${_killedLastNight!.player.name.toUpperCase()} TEWAS!',
                    textAlign: TextAlign.center,
                    style: AppTheme.mono(
                      size: 24,
                      weight: FontWeight.w800,
                      color: _killedLastNight == null
                          ? AppTheme.success
                          : AppTheme.danger,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _killedLastNight == null
                        ? 'Doctor berhasil menyelamatkan korban semalam!'
                        : 'Warga kehilangan ${_killedLastNight!.player.name}.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: () {
                      if (winnerAfterNight != null) {
                        setState(() {
                          _winner = winnerAfterNight;
                          _phase = _WerewolfPhase.result;
                        });
                      } else {
                        setState(() => _phase = _WerewolfPhase.discussion);
                      }
                    },
                    child: Text(
                      winnerAfterNight != null
                          ? 'Lihat Pemenang'
                          : 'Mulai Diskusi Siang',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      case _WerewolfPhase.discussion:
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text('DISKUSI SIANG • HARI $_dayNumber'),
            actions: [
              IconButton(icon: const Icon(Icons.close), onPressed: _confirmExit),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  CountdownTimer(
                    initialMinutes: widget.discussionMinutes,
                    accentColor: AppTheme.undercover,
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.separated(
                      itemCount: alive.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) => ListTile(
                        tileColor: AppTheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: AppTheme.border),
                        ),
                        leading: const Icon(Icons.person_rounded,
                            color: AppTheme.civilian),
                        title: Text(alive[idx].player.name),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.danger,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () =>
                        setState(() => _phase = _WerewolfPhase.vote),
                    icon: const Icon(Icons.how_to_vote_rounded),
                    label: const Text('Voting Eliminasi'),
                  ),
                ],
              ),
            ),
          ),
        );
      case _WerewolfPhase.vote:
        return _buildNightPickList(
          title: 'VOTING ELIMINASI',
          subtitle: 'Pilih 1 pemain untuk dieliminasi hari ini.',
          accent: AppTheme.danger,
          candidates: alive,
          onPick: _onVoteEliminate,
        );
      case _WerewolfPhase.result:
        final villagersWon = _winner == WerewolfWinner.villagers;
        final color = villagersWon ? AppTheme.civilian : AppTheme.undercover;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('HASIL WEREWOLF'),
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
                    child: Text(
                      villagersWon ? 'WARGA MENANG!' : 'WEREWOLF MENANG!',
                      textAlign: TextAlign.center,
                      style: AppTheme.mono(
                        size: 24,
                        weight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.separated(
                      itemCount: _states.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final s = _states[idx];
                        return ListTile(
                          tileColor: AppTheme.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          title: Text(
                            s.player.name,
                            style: TextStyle(
                              decoration: s.isAlive
                                  ? null
                                  : TextDecoration.lineThrough,
                            ),
                          ),
                          trailing: Text(
                            s.role.label,
                            style: AppTheme.mono(
                              size: 11,
                              color: s.role == WerewolfRole.werewolf
                                  ? AppTheme.undercover
                                  : AppTheme.civilian,
                            ),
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
                    onPressed: _startNewGame,
                    child: const Text('Main Lagi'),
                  ),
                  const SizedBox(height: 8),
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

  Widget _buildNightPickList({
    required String title,
    required String subtitle,
    required Color accent,
    required List<WerewolfPlayerState> candidates,
    required ValueChanged<WerewolfPlayerState> onPick,
  }) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(title, style: AppTheme.mono(size: 14, color: accent)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(subtitle, style: const TextStyle(color: AppTheme.textSecondary)),
              const SizedBox(height: 14),
              Expanded(
                child: ListView.separated(
                  itemCount: candidates.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final s = candidates[idx];
                    return ListTile(
                      tileColor: AppTheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: accent.withValues(alpha: 0.4)),
                      ),
                      title: Text(
                        s.player.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      trailing: Text(
                        'PILIH',
                        style: AppTheme.mono(size: 11, color: accent),
                      ),
                      onTap: () => onPick(s),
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
