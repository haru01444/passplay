import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../core/models/game_pack_models.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../data/json_loader.dart';
import '../../shared_widgets/hold_to_reveal.dart';
import '../../shared_widgets/pass_screen.dart';

enum _WavelengthPhase { loading, error, passPsychic, revealTarget, guess, result }

/// Hitung skor jarak Wavelength (0..100).
int calculateWavelengthScore(int target, int guess) {
  final diff = (target - guess).abs();
  if (diff <= 5) return 4;
  if (diff <= 12) return 3;
  if (diff <= 20) return 2;
  return 0;
}

class WavelengthScreen extends StatefulWidget {
  const WavelengthScreen({super.key, required this.players});

  final List<Player> players;

  @override
  State<WavelengthScreen> createState() => _WavelengthScreenState();
}

class _WavelengthScreenState extends State<WavelengthScreen> {
  final Random _rng = Random();
  _WavelengthPhase _phase = _WavelengthPhase.loading;
  String? _error;
  List<WavelengthSpectrum> _spectrums = const [];

  late WavelengthSpectrum _spectrum;
  int _psychicIndex = 0;
  int _target = 50;
  double _guess = 50;
  int _totalScore = 0;
  int _rounds = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await JsonLoader.loadWavelengthSpectrums();
      if (!mounted) return;
      _spectrums = list;
      _startRound();
    } on AssetLoadException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _phase = _WavelengthPhase.error;
      });
    }
  }

  void _startRound() {
    setState(() {
      _spectrum = _spectrums[_rng.nextInt(_spectrums.length)];
      _target = 10 + _rng.nextInt(81); // 10..90
      _guess = 50;
      _phase = _WavelengthPhase.passPsychic;
    });
  }

  Future<void> _confirmExit() async {
    final exit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Wavelength?'),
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
    final psychic = widget.players[_psychicIndex % widget.players.length];

    switch (_phase) {
      case _WavelengthPhase.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case _WavelengthPhase.error:
        return Scaffold(
          appBar: AppBar(title: const Text('WAVELENGTH')),
          body: Center(child: Text(_error ?? 'Gagal memuat spektrum.')),
        );
      case _WavelengthPhase.passPsychic:
        return PassScreen(
          gameTitle: 'Wavelength • Psychic',
          playerName: psychic.name,
          playerIndex: 0,
          totalPlayers: 1,
          accentColor: AppTheme.civilian,
          onExitRequested: _confirmExit,
          onReady: () => setState(() => _phase = _WavelengthPhase.revealTarget),
        );
      case _WavelengthPhase.revealTarget:
        return HoldToReveal(
          key: ValueKey('wl_${_spectrum.id}_$_rounds'),
          gameTitle: 'Wavelength',
          playerName: psychic.name,
          playerIndex: 0,
          totalPlayers: 1,
          isLastPlayer: true,
          accentColor: AppTheme.civilian,
          onExitRequested: _confirmExit,
          revealedContent: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildSpectrumHeader(),
              const SizedBox(height: 18),
              SizedBox(
                height: 150,
                width: double.infinity,
                child: CustomPaint(
                  painter: _WavelengthDialPainter(
                    guess: _target.toDouble(),
                    target: _target.toDouble(),
                    showTarget: true,
                    showGuessNeedle: true,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'TARGET: $_target / 100',
                style: AppTheme.mono(
                  size: 20,
                  weight: FontWeight.w800,
                  color: AppTheme.spy,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Berikan 1 petunjuk agar temanmu menggeser jarum tepat ke zona target.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
            ],
          ),
          onDone: () => setState(() => _phase = _WavelengthPhase.guess),
        );
      case _WavelengthPhase.guess:
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text('WAVELENGTH • ${psychic.name.toUpperCase()}'),
            actions: [
              IconButton(icon: const Icon(Icons.close), onPressed: _confirmExit),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text(
                    'Dengarkan petunjuk dari Psychic, lalu geser jarum ke posisi yang paling tepat.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                  const Spacer(),
                  _buildSpectrumHeader(),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 180,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _WavelengthDialPainter(
                        guess: _guess,
                        target: _target.toDouble(),
                        showTarget: false,
                        showGuessNeedle: true,
                      ),
                    ),
                  ),
                  Text(
                    '${_guess.round()}',
                    style: AppTheme.mono(
                      size: 36,
                      weight: FontWeight.w800,
                      color: AppTheme.civilian,
                    ),
                  ),
                  Slider(
                    value: _guess,
                    min: 0,
                    max: 100,
                    activeColor: AppTheme.civilian,
                    inactiveColor: AppTheme.surfaceElevated,
                    onChanged: (v) => setState(() => _guess = v),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: () {
                      final pts = calculateWavelengthScore(_target, _guess.round());
                      setState(() {
                        _rounds++;
                        _totalScore += pts;
                        _phase = _WavelengthPhase.result;
                      });
                    },
                    child: const Text('Kunci Tebakan & Buka Target'),
                  ),
                ],
              ),
            ),
          ),
        );
      case _WavelengthPhase.result:
        final roundPts = calculateWavelengthScore(_target, _guess.round());
        final color = roundPts >= 3
            ? AppTheme.success
            : roundPts == 2
                ? AppTheme.spy
                : AppTheme.danger;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('HASIL WAVELENGTH'),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  _buildSpectrumHeader(),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 170,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _WavelengthDialPainter(
                        guess: _guess,
                        target: _target.toDouble(),
                        showTarget: true,
                        showGuessNeedle: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '+$roundPts POIN',
                    style: AppTheme.mono(
                      size: 32,
                      weight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Target: $_target  •  Tebakan: ${_guess.round()}  •  Selisih: ${(_target - _guess.round()).abs()}',
                    style: AppTheme.mono(
                      size: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Text(
                      'TOTAL SKOR: $_totalScore ($_rounds ronde)',
                      style: AppTheme.mono(size: 14, color: AppTheme.civilian),
                    ),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: () {
                      _psychicIndex++;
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

  Widget _buildSpectrumHeader() {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              color: AppTheme.undercoverBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.undercover.withValues(alpha: 0.45),
              ),
            ),
            child: Text(
              _spectrum.left,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Icon(Icons.compare_arrows_rounded, color: AppTheme.textMuted),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              color: AppTheme.civilianBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.civilian.withValues(alpha: 0.45),
              ),
            ),
            child: Text(
              _spectrum.right,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

class _WavelengthDialPainter extends CustomPainter {
  _WavelengthDialPainter({
    required this.guess,
    required this.target,
    required this.showTarget,
    required this.showGuessNeedle,
  });

  final double guess;
  final double target;
  final bool showTarget;
  final bool showGuessNeedle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 10);
    final radius = min(size.width / 2 - 16, size.height - 20);
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Base semicircle arc
    final basePaint = Paint()
      ..color = AppTheme.surfaceElevated
      ..style = PaintingStyle.stroke
      ..strokeWidth = 34
      ..strokeCap = StrokeCap.butt;
    canvas.drawArc(rect, pi, pi, false, basePaint);

    // Target bands
    if (showTarget) {
      void drawBand(double halfWidth, Color color) {
        final startVal = (target - halfWidth).clamp(0, 100);
        final endVal = (target + halfWidth).clamp(0, 100);
        final startAngle = pi + (startVal / 100) * pi;
        final sweepAngle = ((endVal - startVal) / 100) * pi;
        final p = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 34
          ..strokeCap = StrokeCap.butt;
        canvas.drawArc(rect, startAngle, sweepAngle, false, p);
      }

      drawBand(20, AppTheme.undercover.withValues(alpha: 0.65));
      drawBand(12, AppTheme.spy.withValues(alpha: 0.85));
      drawBand(5, AppTheme.success);
    }

    // Guess needle
    if (showGuessNeedle) {
      final angle = pi + (guess / 100) * pi;
      final tip = Offset(
        center.dx + (radius + 6) * cos(angle),
        center.dy + (radius + 6) * sin(angle),
      );
      final needlePaint = Paint()
        ..color = AppTheme.textPrimary
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(center, tip, needlePaint);
      canvas.drawCircle(center, 8, Paint()..color = AppTheme.textPrimary);
    }
  }

  @override
  bool shouldRepaint(covariant _WavelengthDialPainter oldDelegate) =>
      oldDelegate.guess != guess ||
      oldDelegate.target != target ||
      oldDelegate.showTarget != showTarget;
}
