import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_theme.dart';

/// Kartu rahasia yang hanya terbuka selama jari ditahan di layar.
/// Dilengkapi `PopScope` agar tombol back Android tidak membocorkan peran pemain sebelumnya.
class HoldToReveal extends StatefulWidget {
  const HoldToReveal({
    super.key,
    required this.playerName,
    required this.playerIndex,
    required this.totalPlayers,
    required this.revealedContent,
    required this.onDone,
    this.isLastPlayer = false,
    this.accentColor = AppTheme.civilian,
    this.gameTitle,
    this.onExitRequested,
  });

  final String playerName;
  final int playerIndex;
  final int totalPlayers;
  final Widget revealedContent;
  final VoidCallback onDone;
  final bool isLastPlayer;
  final Color accentColor;
  final String? gameTitle;
  final VoidCallback? onExitRequested;

  @override
  State<HoldToReveal> createState() => _HoldToRevealState();
}

class _HoldToRevealState extends State<HoldToReveal> {
  bool _isRevealing = false;
  bool _hasRevealedOnce = false;

  void _startReveal() {
    if (_isRevealing) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _isRevealing = true;
      _hasRevealedOnce = true;
    });
  }

  void _stopReveal() {
    if (!_isRevealing) return;
    setState(() {
      _isRevealing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final buttonLabel = widget.isLastPlayer
        ? 'Selesai & Mulai Diskusi'
        : 'Selesai & Oper ke Berikutnya';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          widget.onExitRequested?.call();
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(
            widget.gameTitle?.toUpperCase() ?? 'KARTU RAHASIA',
            style: AppTheme.mono(
              size: 14,
              weight: FontWeight.w700,
              color: AppTheme.textSecondary,
              letterSpacing: 1.5,
            ),
          ),
          actions: [
            if (widget.onExitRequested != null)
              IconButton(
                tooltip: 'Keluar ronde',
                icon: const Icon(Icons.close, color: AppTheme.textMuted),
                onPressed: widget.onExitRequested,
              ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              children: [
                Text(
                  widget.playerName,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'PEMAIN ${widget.playerIndex + 1} / ${widget.totalPlayers}',
                  style: AppTheme.mono(
                    size: 12,
                    weight: FontWeight.w600,
                    color: AppTheme.textMuted,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) => _startReveal(),
                    onTapUp: (_) => _stopReveal(),
                    onTapCancel: _stopReveal,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: _isRevealing
                            ? AppTheme.surfaceElevated
                            : AppTheme.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: _isRevealing
                              ? widget.accentColor
                              : AppTheme.border,
                          width: _isRevealing ? 2 : 1.5,
                        ),
                      ),
                      child: _isRevealing
                          ? widget.revealedContent
                          : _HiddenCardContent(
                              hasRevealedOnce: _hasRevealedOnce,
                              accentColor: widget.accentColor,
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _hasRevealedOnce
                          ? Icons.check_circle_outline_rounded
                          : Icons.touch_app_rounded,
                      size: 16,
                      color: _hasRevealedOnce
                          ? AppTheme.success
                          : AppTheme.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _hasRevealedOnce
                          ? 'Kartu sudah dilihat. Lepas jari untuk menutup.'
                          : 'Tahan kartu di atas untuk melihat peranmu.',
                      style: TextStyle(
                        fontSize: 13,
                        color: _hasRevealedOnce
                            ? AppTheme.success
                            : AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _hasRevealedOnce ? widget.onDone : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.accentColor,
                    foregroundColor: AppTheme.background,
                    disabledBackgroundColor: AppTheme.surfaceElevated,
                    disabledForegroundColor: AppTheme.textMuted,
                  ),
                  child: Text(buttonLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HiddenCardContent extends StatelessWidget {
  const _HiddenCardContent({
    required this.hasRevealedOnce,
    required this.accentColor,
  });

  final bool hasRevealedOnce;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.fingerprint_rounded,
          size: 72,
          color: accentColor.withValues(alpha: 0.8),
        ),
        const SizedBox(height: 20),
        Text(
          'TAHAN UNTUK MELIHAT',
          textAlign: TextAlign.center,
          style: AppTheme.mono(
            size: 16,
            weight: FontWeight.w700,
            color: AppTheme.textPrimary,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          hasRevealedOnce
              ? 'Tahan lagi jika perlu memastikan ulang.\nKartu tertutup otomatis saat jari dilepas.'
              : 'Kartu akan tertutup otomatis begitu\njari kamu dilepas dari layar.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            color: AppTheme.textSecondary,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}
