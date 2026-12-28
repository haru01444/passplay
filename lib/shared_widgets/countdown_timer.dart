import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/wakelock_helper.dart';

/// Timer hitung mundur diskusi dengan `JetBrains Mono`, Pause/Resume,
/// wakelock otomatis, dan notifikasi getar + bunyi sistem saat waktu habis.
class CountdownTimer extends StatefulWidget {
  const CountdownTimer({
    super.key,
    required this.initialMinutes,
    this.autoStart = true,
    this.accentColor = AppTheme.civilian,
    this.onTimeUp,
    this.allowDurationSwitch = false,
  });

  final int initialMinutes;
  final bool autoStart;
  final Color accentColor;
  final VoidCallback? onTimeUp;
  final bool allowDurationSwitch;

  @override
  State<CountdownTimer> createState() => _CountdownTimerState();
}

class _CountdownTimerState extends State<CountdownTimer> {
  static const List<int> _presetMinutes = [3, 5, 7];

  Timer? _timer;
  late int _selectedMinutes;
  late int _remainingSeconds;
  bool _isRunning = false;
  bool _isFinished = false;

  @override
  void initState() {
    super.initState();
    _selectedMinutes = widget.initialMinutes;
    _remainingSeconds = _selectedMinutes * 60;
    if (widget.autoStart) {
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WakelockHelper.disable();
    super.dispose();
  }

  void _startTimer() {
    if (_isFinished) return;
    _timer?.cancel();
    WakelockHelper.enable();
    setState(() {
      _isRunning = true;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        WakelockHelper.disable();
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
        setState(() {
          _remainingSeconds = 0;
          _isRunning = false;
          _isFinished = true;
        });
        widget.onTimeUp?.call();
      } else {
        setState(() {
          _remainingSeconds--;
        });
      }
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    WakelockHelper.disable();
    setState(() {
      _isRunning = false;
    });
  }

  void _toggleTimer() {
    if (_isFinished) {
      _resetTimer(_selectedMinutes);
      _startTimer();
    } else if (_isRunning) {
      _pauseTimer();
    } else {
      _startTimer();
    }
  }

  void _resetTimer(int minutes) {
    _timer?.cancel();
    WakelockHelper.disable();
    setState(() {
      _selectedMinutes = minutes;
      _remainingSeconds = minutes * 60;
      _isRunning = false;
      _isFinished = false;
    });
  }

  String _formatTime(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final totalSeconds = _selectedMinutes * 60;
    final progress = totalSeconds > 0 ? _remainingSeconds / totalSeconds : 0.0;
    final isUrgent = _remainingSeconds <= 30 && !_isFinished;
    final displayColor = _isFinished
        ? AppTheme.danger
        : isUrgent
            ? AppTheme.undercover
            : widget.accentColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _isFinished
              ? AppTheme.danger
              : isUrgent
                  ? AppTheme.undercover
                  : AppTheme.border,
          width: _isFinished || isUrgent ? 1.5 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _isFinished
                ? 'WAKTU HABIS!'
                : _isRunning
                    ? 'DISKUSI BERJALAN'
                    : 'TIMER DIJEDA',
            style: AppTheme.mono(
              size: 12,
              weight: FontWeight.w700,
              color: displayColor,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _formatTime(_remainingSeconds),
            style: AppTheme.mono(
              size: 56,
              weight: FontWeight.w700,
              color: displayColor,
              letterSpacing: 2,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: AppTheme.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(displayColor),
            ),
          ),
          if (widget.allowDurationSwitch) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: _presetMinutes.map((min) {
                final selected = min == _selectedMinutes;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(
                      '$min mnt',
                      style: AppTheme.mono(
                        size: 12,
                        color:
                            selected ? AppTheme.background : AppTheme.textSecondary,
                      ),
                    ),
                    selected: selected,
                    selectedColor: widget.accentColor,
                    backgroundColor: AppTheme.surfaceElevated,
                    side: BorderSide(
                      color: selected ? widget.accentColor : AppTheme.border,
                    ),
                    onSelected: (_) => _resetTimer(min),
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _toggleTimer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isRunning
                        ? AppTheme.surfaceElevated
                        : widget.accentColor,
                    foregroundColor: _isRunning
                        ? AppTheme.textPrimary
                        : AppTheme.background,
                    minimumSize: const Size(0, 48),
                    side: _isRunning
                        ? const BorderSide(color: AppTheme.border)
                        : null,
                  ),
                  icon: Icon(
                    _isFinished
                        ? Icons.replay_rounded
                        : _isRunning
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                  ),
                  label: Text(
                    _isFinished
                        ? 'Ulangi'
                        : _isRunning
                            ? 'Pause'
                            : 'Resume',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                tooltip: 'Reset timer',
                onPressed: () => _resetTimer(_selectedMinutes),
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.surfaceElevated,
                  foregroundColor: AppTheme.textSecondary,
                  minimumSize: const Size(48, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppTheme.border),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
