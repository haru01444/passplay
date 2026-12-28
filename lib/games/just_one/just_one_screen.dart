import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../data/json_loader.dart';
import '../../shared_widgets/pass_screen.dart';

enum _JustOnePhase { loading, error, passClue, writeClue, guess, result }

/// Pure helper untuk menyaring petunjuk kembar (case-insensitive).
List<String> filterDuplicateClues(List<String> rawClues) {
  final counts = <String, int>{};
  for (final c in rawClues) {
    final norm = c.trim().toLowerCase();
    if (norm.isNotEmpty) {
      counts[norm] = (counts[norm] ?? 0) + 1;
    }
  }
  return rawClues
      .map((c) => c.trim())
      .where((c) => c.isNotEmpty && counts[c.toLowerCase()] == 1)
      .toList();
}

class JustOneScreen extends StatefulWidget {
  const JustOneScreen({super.key, required this.players});

  final List<Player> players;

  @override
  State<JustOneScreen> createState() => _JustOneScreenState();
}

class _JustOneScreenState extends State<JustOneScreen> {
  final Random _rng = Random();
  final TextEditingController _clueController = TextEditingController();

  _JustOnePhase _phase = _JustOnePhase.loading;
  String? _error;
  List<String> _words = const [];
  String _secretWord = '';
  int _guesserIndex = 0;
  int _clueGiverPos = 0;
  int _roundScore = 0;
  int _roundsPlayed = 0;
  bool _lastCorrect = false;
  List<Player> _clueGivers = const [];
  final List<String> _submittedClues = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _clueController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final words = await JsonLoader.loadJustOneWords();
      if (!mounted) return;
      _words = words;
      _startRound();
    } on AssetLoadException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _phase = _JustOnePhase.error;
      });
    }
  }

  void _startRound() {
    final guesser = widget.players[_guesserIndex % widget.players.length];
    _clueGivers = widget.players.where((p) => p.id != guesser.id).toList();
    _submittedClues.clear();
    _clueGiverPos = 0;
    _clueController.clear();
    setState(() {
      _secretWord = _words[_rng.nextInt(_words.length)];
      _phase = _JustOnePhase.passClue;
    });
  }

  void _submitClue() {
    final text = _clueController.text.trim();
    if (text.isEmpty) return;
    _submittedClues.add(text);
    _clueController.clear();
    if (_clueGiverPos + 1 < _clueGivers.length) {
      setState(() {
        _clueGiverPos++;
        _phase = _JustOnePhase.passClue;
      });
    } else {
      setState(() => _phase = _JustOnePhase.guess);
    }
  }

  void _finishRound(bool correct) {
    setState(() {
      _roundsPlayed++;
      _lastCorrect = correct;
      if (correct) _roundScore++;
      _phase = _JustOnePhase.result;
    });
  }

  Future<void> _confirmExit() async {
    final exit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Just One?'),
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
    final guesser = widget.players[_guesserIndex % widget.players.length];

    switch (_phase) {
      case _JustOnePhase.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case _JustOnePhase.error:
        return Scaffold(
          appBar: AppBar(title: const Text('JUST ONE')),
          body: Center(child: Text(_error ?? 'Gagal memuat kata.')),
        );
      case _JustOnePhase.passClue:
        final giver = _clueGivers[_clueGiverPos];
        return PassScreen(
          gameTitle: 'Just One • Penebak: ${guesser.name}',
          playerName: giver.name,
          playerIndex: _clueGiverPos,
          totalPlayers: _clueGivers.length,
          accentColor: AppTheme.success,
          onExitRequested: _confirmExit,
          onReady: () => setState(() => _phase = _JustOnePhase.writeClue),
        );
      case _JustOnePhase.writeClue:
        final giver = _clueGivers[_clueGiverPos];
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _confirmExit();
          },
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              title: Text('PETUNJUK • ${giver.name.toUpperCase()}'),
              actions: [
                IconButton(icon: const Icon(Icons.close), onPressed: _confirmExit),
              ],
            ),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      'KATA RAHASIA UNTUK ${guesser.name.toUpperCase()}',
                      textAlign: TextAlign.center,
                      style: AppTheme.mono(
                        size: 11,
                        color: AppTheme.textMuted,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppTheme.success, width: 1.5),
                      ),
                      child: Text(
                        _secretWord,
                        textAlign: TextAlign.center,
                        style: AppTheme.mono(
                          size: 30,
                          weight: FontWeight.w800,
                          color: AppTheme.success,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _clueController,
                      autofocus: true,
                      textCapitalization: TextCapitalization.words,
                      onSubmitted: (_) => _submitClue(),
                      decoration: const InputDecoration(
                        labelText: 'Ketik 1 kata petunjuk',
                        hintText: 'Petunjuk kembar akan dihapus otomatis!',
                      ),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.success,
                        foregroundColor: AppTheme.background,
                      ),
                      onPressed: _submitClue,
                      child: const Text('Simpan Petunjuk'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      case _JustOnePhase.guess:
        final validClues = filterDuplicateClues(_submittedClues);
        final removedCount = _submittedClues.length - validClues.length;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text('GILIRAN ${guesser.name.toUpperCase()} MENEBAK'),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    removedCount > 0
                        ? '$removedCount petunjuk kembar otomatis dihapus!'
                        : 'Semua petunjuk unik dan valid!',
                    style: AppTheme.mono(
                      size: 12,
                      color: removedCount > 0
                          ? AppTheme.undercover
                          : AppTheme.success,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: validClues.isEmpty
                        ? const Center(
                            child: Text(
                              'Semua petunjuk kembar dan terhapus!\nPenebak harus menebak tanpa petunjuk.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppTheme.textSecondary),
                            ),
                          )
                        : Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            alignment: WrapAlignment.center,
                            children: validClues
                                .map(
                                  (c) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.surfaceElevated,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppTheme.success
                                            .withValues(alpha: 0.6),
                                      ),
                                    ),
                                    child: Text(
                                      c,
                                      style: AppTheme.mono(
                                        size: 18,
                                        weight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppTheme.danger),
                            foregroundColor: AppTheme.danger,
                          ),
                          onPressed: () => _finishRound(false),
                          child: const Text('Salah / Lewat'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.success,
                            foregroundColor: AppTheme.background,
                          ),
                          onPressed: () => _finishRound(true),
                          child: const Text('Benar!'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      case _JustOnePhase.result:
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('HASIL JUST ONE'),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _lastCorrect ? 'TEBAKAN BENAR!' : 'BELUM TEPAT',
                    style: AppTheme.mono(
                      size: 24,
                      weight: FontWeight.w800,
                      color: _lastCorrect ? AppTheme.success : AppTheme.danger,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Kata rahasianya:',
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _secretWord,
                    style: AppTheme.mono(size: 32, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Text(
                      'SKOR CO-OP: $_roundScore / $_roundsPlayed',
                      style: AppTheme.mono(size: 16, color: AppTheme.success),
                    ),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.success,
                      foregroundColor: AppTheme.background,
                    ),
                    onPressed: () {
                      _guesserIndex++;
                      _startRound();
                    },
                    child: const Text('Ronde Berikutnya'),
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
}
