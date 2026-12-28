import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';

/// Layar transisi oper HP antar pemain untuk mencegah kebocoran peran.
class PassScreen extends StatelessWidget {
  const PassScreen({
    super.key,
    required this.playerName,
    required this.playerIndex,
    required this.totalPlayers,
    required this.onReady,
    this.gameTitle,
    this.accentColor = AppTheme.civilian,
    this.onExitRequested,
  });

  final String playerName;
  final int playerIndex;
  final int totalPlayers;
  final VoidCallback onReady;
  final String? gameTitle;
  final Color accentColor;
  final VoidCallback? onExitRequested;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          onExitRequested?.call();
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(
            gameTitle?.toUpperCase() ?? 'PASS & PLAY',
            style: AppTheme.mono(
              size: 14,
              weight: FontWeight.w700,
              color: AppTheme.textSecondary,
              letterSpacing: 1.5,
            ),
          ),
          actions: [
            if (onExitRequested != null)
              IconButton(
                tooltip: 'Keluar ronde',
                icon: const Icon(Icons.close, color: AppTheme.textMuted),
                onPressed: onExitRequested,
              ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              children: [
                // Indikator urutan pemain
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Text(
                    'PEMAIN ${playerIndex + 1} / $totalPlayers',
                    style: AppTheme.mono(
                      size: 13,
                      weight: FontWeight.w700,
                      color: accentColor,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.45),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    Icons.phone_android_rounded,
                    size: 40,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Oper HP ke',
                  style: AppTheme.mono(
                    size: 16,
                    weight: FontWeight.w500,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  playerName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pastikan tidak ada pemain lain yang mengintip layar.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.textMuted,
                    height: 1.4,
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: AppTheme.background,
                  ),
                  onPressed: onReady,
                  child: const Text('Saya sudah pegang HP'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
