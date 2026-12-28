import 'dart:async';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../../core/models/game_pack_models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/wakelock_helper.dart';
import '../../data/json_loader.dart';

enum _HeadsUpPhase { loading, error, setup, playing, result }

class HeadsUpScreen extends StatefulWidget {
  const HeadsUpScreen({super.key});

  @override
  State<HeadsUpScreen> createState() => _HeadsUpScreenState();
}

class _HeadsUpScreenState extends State<HeadsUpScreen> {
  final Random _rng = Random();
  _HeadsUpPhase _phase = _HeadsUpPhase.loading;
  String? _error;
  List<HeadsUpDeck> _decks = const [];
  HeadsUpDeck? _selectedDeck;
  int _durationSeconds = 60;

  List<String> _items = const [];
  int _itemIndex = 0;
  int _remaining = 60;
  int _correct = 0;
  int _passed = 0;
  final List<MapEntry<String, bool>> _history = [];

  Timer? _timer;
  StreamSubscription<AccelerometerEvent>? _accelSub;
  DateTime _lastTiltAction = DateTime.fromMillisecondsSinceEpoch(0);
  bool _tiltCooldown = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _stopSensorsAndTimer();
    super.dispose();
  }

  void _stopSensorsAndTimer() {
    _timer?.cancel();
    _accelSub?.cancel();
    WakelockHelper.disable();
  }

  Future<void> _load() async {
    try {
      final decks = await JsonLoader.loadHeadsUpDecks();
      if (!mounted) return;
      setState(() {
        _decks = decks;
        _selectedDeck = decks.first;
        _phase = _HeadsUpPhase.setup;
      });
    } on AssetLoadException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _phase = _HeadsUpPhase.error;
      });
    }
  }

  void _startGame() {
    final deck = _selectedDeck;
    if (deck == null) return;
    _items = List<String>.from(deck.items)..shuffle(_rng);
    _itemIndex = 0;
    _remaining = _durationSeconds;
    _correct = 0;
    _passed = 0;
    _history.clear();
    _tiltCooldown = false;

    WakelockHelper.enable();
    setState(() => _phase = _HeadsUpPhase.playing);

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_remaining <= 1) {
        _finishGame();
      } else {
        setState(() => _remaining--);
      }
    });

    try {
      _accelSub = accelerometerEventStream().listen((event) {
        if (!mounted || _phase != _HeadsUpPhase.playing) return;
        final now = DateTime.now();
        if (now.difference(_lastTiltAction).inMilliseconds < 650) return;

        // Miring ke bawah (Benar) atau ke atas (Pass) saat HP di dahi.
        if (!_tiltCooldown && event.z < -6.5) {
          _tiltCooldown = true;
          _lastTiltAction = now;
          _recordAnswer(true);
        } else if (!_tiltCooldown && event.z > 6.5) {
          _tiltCooldown = true;
          _lastTiltAction = now;
          _recordAnswer(false);
        } else if (_tiltCooldown && event.z.abs() < 3.5) {
          _tiltCooldown = false;
        }
      });
    } catch (_) {
      // Fallback tombol layar tetap tersedia di semua perangkat.
    }
  }

  void _recordAnswer(bool isCorrect) {
    if (_phase != _HeadsUpPhase.playing) return;
    HapticFeedback.mediumImpact();
    final word = _items[_itemIndex % _items.length];
    _history.add(MapEntry(word, isCorrect));
    setState(() {
      if (isCorrect) {
        _correct++;
      } else {
        _passed++;
      }
      _itemIndex++;
    });
  }

  void _finishGame() {
    _stopSensorsAndTimer();
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
    if (!mounted) return;
    setState(() => _phase = _HeadsUpPhase.result);
  }

  @override
  Widget build(BuildContext context) {
    switch (_phase) {
      case _HeadsUpPhase.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case _HeadsUpPhase.error:
        return Scaffold(
          appBar: AppBar(title: const Text('HEADS UP!')),
          body: Center(child: Text(_error ?? 'Gagal memuat deck.')),
        );
      case _HeadsUpPhase.setup:
        return Scaffold(
          appBar: AppBar(title: const Text('HEADS UP! / TEBAK GAYA')),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Taruh HP di dahi menghadap teman.\n'
                    '• Miring ke bawah / tombol hijau = BENAR\n'
                    '• Miring ke atas / tombol kuning = PASS',
                    style: TextStyle(color: AppTheme.textSecondary, height: 1.45),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'PILIH KATEGORI',
                    style: AppTheme.mono(size: 12, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.separated(
                      itemCount: _decks.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, idx) {
                        final deck = _decks[idx];
                        final selected = _selectedDeck?.id == deck.id;
                        return ListTile(
                          tileColor: selected
                              ? AppTheme.civilianBg
                              : AppTheme.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: selected
                                  ? AppTheme.civilian
                                  : AppTheme.border,
                            ),
                          ),
                          title: Text(
                            deck.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${deck.items.length} kartu',
                            style: const TextStyle(color: AppTheme.textMuted),
                          ),
                          trailing: selected
                              ? const Icon(Icons.check_circle_rounded,
                                  color: AppTheme.civilian)
                              : null,
                          onTap: () => setState(() => _selectedDeck = deck),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [60, 90].map((sec) {
                      final selected = _durationSeconds == sec;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: sec == 60 ? 8 : 0),
                          child: ChoiceChip(
                            label: Text('$sec detik'),
                            selected: selected,
                            selectedColor: AppTheme.civilian,
                            labelStyle: TextStyle(
                              color: selected
                                  ? AppTheme.background
                                  : AppTheme.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                            onSelected: (_) =>
                                setState(() => _durationSeconds = sec),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _startGame,
                    child: const Text('Mulai Tebak Gaya'),
                  ),
                ],
              ),
            ),
          ),
        );
      case _HeadsUpPhase.playing:
        final word = _items[_itemIndex % _items.length];
        return Scaffold(
          backgroundColor: AppTheme.background,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_remaining}s',
                        style: AppTheme.mono(
                          size: 28,
                          weight: FontWeight.w800,
                          color: _remaining <= 10
                              ? AppTheme.danger
                              : AppTheme.civilian,
                        ),
                      ),
                      Text(
                        '✓ $_correct   •   → $_passed',
                        style: AppTheme.mono(
                          size: 16,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.stop_circle_outlined,
                            color: AppTheme.danger),
                        onPressed: _finishGame,
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 48,
                      horizontal: 20,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppTheme.civilian, width: 2),
                    ),
                    child: Text(
                      word.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: AppTheme.mono(
                        size: 32,
                        weight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.spy,
                            foregroundColor: AppTheme.background,
                            minimumSize: const Size(0, 64),
                          ),
                          onPressed: () => _recordAnswer(false),
                          child: const Text('PASS'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.success,
                            foregroundColor: AppTheme.background,
                            minimumSize: const Size(0, 64),
                          ),
                          onPressed: () => _recordAnswer(true),
                          child: const Text('BENAR'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      case _HeadsUpPhase.result:
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('HASIL HEADS UP!'),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    'SKOR: $_correct',
                    style: AppTheme.mono(
                      size: 36,
                      weight: FontWeight.w800,
                      color: AppTheme.success,
                    ),
                  ),
                  Text(
                    'Pass: $_passed',
                    style: AppTheme.mono(size: 14, color: AppTheme.spy),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.separated(
                      itemCount: _history.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final entry = _history[idx];
                        return ListTile(
                          tileColor: AppTheme.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          title: Text(entry.key),
                          trailing: Icon(
                            entry.value
                                ? Icons.check_circle_rounded
                                : Icons.fast_forward_rounded,
                            color: entry.value ? AppTheme.success : AppTheme.spy,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: _startGame,
                    child: const Text('Main Lagi'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () =>
                        setState(() => _phase = _HeadsUpPhase.setup),
                    child: const Text('Ganti Kategori'),
                  ),
                ],
              ),
            ),
          ),
        );
    }
  }
}
