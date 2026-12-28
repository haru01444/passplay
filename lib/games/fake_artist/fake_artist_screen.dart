import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../data/json_loader.dart';
import '../../shared_widgets/hold_to_reveal.dart';
import '../../shared_widgets/pass_screen.dart';

enum _FakeArtistPhase { loading, error, passReveal, reveal, draw, vote, result }

class _Stroke {
  _Stroke({required this.color, required this.points});
  final Color color;
  final List<Offset> points;
}

class FakeArtistScreen extends StatefulWidget {
  const FakeArtistScreen({super.key, required this.players});

  final List<Player> players;

  @override
  State<FakeArtistScreen> createState() => _FakeArtistScreenState();
}

class _FakeArtistScreenState extends State<FakeArtistScreen> {
  static const List<Color> _palette = [
    Color(0xFF0EA5E9),
    Color(0xFFEF4444),
    Color(0xFF22C55E),
    Color(0xFFF59E0B),
    Color(0xFFA855F7),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
    Color(0xFF64748B),
  ];

  final Random _rng = Random();
  _FakeArtistPhase _phase = _FakeArtistPhase.loading;
  String? _error;
  List<String> _words = const [];

  String _secretWord = '';
  int _fakeIndex = 0;
  int _currentPlayerIndex = 0;
  int _turnCount = 0;
  bool _hasDrawnThisTurn = false;
  bool _isDrawingNow = false;
  bool _fakeCaught = false;
  final List<_Stroke> _strokes = [];

  int get _totalDrawTurns => widget.players.length * 2;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final words = await JsonLoader.loadFakeArtistWords();
      if (!mounted) return;
      _words = words;
      _startRound();
    } on AssetLoadException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _phase = _FakeArtistPhase.error;
      });
    }
  }

  void _startRound() {
    setState(() {
      _secretWord = _words[_rng.nextInt(_words.length)];
      _fakeIndex = _rng.nextInt(widget.players.length);
      _currentPlayerIndex = 0;
      _turnCount = 0;
      _hasDrawnThisTurn = false;
      _isDrawingNow = false;
      _fakeCaught = false;
      _strokes.clear();
      _phase = _FakeArtistPhase.passReveal;
    });
  }

  Future<void> _confirmExit() async {
    final exit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Fake Artist?'),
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

  void _finishDrawTurn() {
    if (_turnCount + 1 >= _totalDrawTurns) {
      setState(() => _phase = _FakeArtistPhase.vote);
    } else {
      setState(() {
        _turnCount++;
        _hasDrawnThisTurn = false;
        _isDrawingNow = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_phase) {
      case _FakeArtistPhase.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case _FakeArtistPhase.error:
        return Scaffold(
          appBar: AppBar(title: const Text('FAKE ARTIST')),
          body: Center(child: Text(_error ?? 'Gagal memuat kata.')),
        );
      case _FakeArtistPhase.passReveal:
        return PassScreen(
          gameTitle: 'Fake Artist',
          playerName: widget.players[_currentPlayerIndex].name,
          playerIndex: _currentPlayerIndex,
          totalPlayers: widget.players.length,
          accentColor: AppTheme.spy,
          onExitRequested: _confirmExit,
          onReady: () => setState(() => _phase = _FakeArtistPhase.reveal),
        );
      case _FakeArtistPhase.reveal:
        final isFake = _currentPlayerIndex == _fakeIndex;
        final isLast = _currentPlayerIndex == widget.players.length - 1;
        return HoldToReveal(
          key: ValueKey('fa_$_currentPlayerIndex'),
          gameTitle: 'Fake Artist',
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
                isFake ? 'PERAN KAMU' : 'OBJEK GAMBAR',
                style: AppTheme.mono(
                  size: 12,
                  color: AppTheme.textSecondary,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isFake ? '?' : _secretWord,
                textAlign: TextAlign.center,
                style: AppTheme.mono(
                  size: isFake ? 64 : 32,
                  weight: FontWeight.w800,
                  color: isFake ? AppTheme.spy : AppTheme.civilian,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isFake
                    ? 'Kamu adalah FAKE ARTIST!\nIkut gambar 1 garis tiap giliran agar tidak ketahuan.'
                    : 'Gambar 1 garis saja tiap giliran tanpa mengangkat jari.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textSecondary, height: 1.4),
              ),
            ],
          ),
          onDone: () {
            if (isLast) {
              setState(() => _phase = _FakeArtistPhase.draw);
            } else {
              setState(() {
                _currentPlayerIndex++;
                _phase = _FakeArtistPhase.passReveal;
              });
            }
          },
        );
      case _FakeArtistPhase.draw:
        final drawerIdx = _turnCount % widget.players.length;
        final drawer = widget.players[drawerIdx];
        final color = _palette[drawerIdx % _palette.length];
        final roundNo = (_turnCount ~/ widget.players.length) + 1;

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text(
              'PUTARAN $roundNo/2 • ${drawer.name.toUpperCase()}',
              style: AppTheme.mono(size: 14, color: color),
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
                  Text(
                    _hasDrawnThisTurn
                        ? 'Garis selesai! Oper HP atau lanjut giliran berikutnya.'
                        : 'Giliran ${drawer.name}: tarik 1 garis tanpa melepas jari.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: GestureDetector(
                        onPanStart: _hasDrawnThisTurn
                            ? null
                            : (details) {
                                setState(() {
                                  _isDrawingNow = true;
                                  _strokes.add(
                                    _Stroke(
                                      color: color,
                                      points: [details.localPosition],
                                    ),
                                  );
                                });
                              },
                        onPanUpdate: !_isDrawingNow
                            ? null
                            : (details) {
                                setState(() {
                                  _strokes.last.points
                                      .add(details.localPosition);
                                });
                              },
                        onPanEnd: !_isDrawingNow
                            ? null
                            : (_) {
                                setState(() {
                                  _isDrawingNow = false;
                                  _hasDrawnThisTurn = true;
                                });
                              },
                        child: Container(
                          width: double.infinity,
                          color: Colors.white,
                          child: CustomPaint(
                            painter: _FakeArtistPainter(_strokes),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _hasDrawnThisTurn ? _finishDrawTurn : null,
                    child: Text(
                      _turnCount + 1 >= _totalDrawTurns
                          ? 'Selesai & Masuk Voting'
                          : 'Selesai & Giliran Berikutnya',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      case _FakeArtistPhase.vote:
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('VOTING FAKE ARTIST'),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 200,
                    width: double.infinity,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        color: Colors.white,
                        child: CustomPaint(
                          painter: _FakeArtistPainter(_strokes),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Siapa si Fake Artist?',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.separated(
                      itemCount: widget.players.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final p = widget.players[idx];
                        return ListTile(
                          tileColor: AppTheme.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: AppTheme.border),
                          ),
                          title: Text(
                            p.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          trailing: Text(
                            'TUDUH',
                            style: AppTheme.mono(size: 11, color: AppTheme.spy),
                          ),
                          onTap: () {
                            setState(() {
                              _fakeCaught = idx == _fakeIndex;
                              _phase = _FakeArtistPhase.result;
                            });
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      case _FakeArtistPhase.result:
        final color = _fakeCaught ? AppTheme.civilian : AppTheme.spy;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('HASIL FAKE ARTIST'),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _fakeCaught
                        ? 'FAKE ARTIST TERTANGKAP!'
                        : 'FAKE ARTIST LOLOS!',
                    textAlign: TextAlign.center,
                    style: AppTheme.mono(
                      size: 22,
                      weight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Fake Artist: ${widget.players[_fakeIndex].name}',
                    style: AppTheme.mono(size: 15, color: AppTheme.spy),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Kata Rahasia: $_secretWord',
                    style: AppTheme.mono(size: 15, color: AppTheme.civilian),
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
}

class _FakeArtistPainter extends CustomPainter {
  _FakeArtistPainter(this.strokes);
  final List<_Stroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 1) {
        canvas.drawCircle(stroke.points.first, 2.5, paint);
        continue;
      }
      final path = Path()..moveTo(stroke.points.first.dx, stroke.points.first.dy);
      for (var i = 1; i < stroke.points.length; i++) {
        path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FakeArtistPainter oldDelegate) => true;
}
