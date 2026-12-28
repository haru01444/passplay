import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palet warna dan tema mode terang yang fun & energik untuk PassPlay,
/// selaras dengan warna logo (Sky Blue, Coral Orange, Sunny Yellow).
class AppTheme {
  AppTheme._();

  // Surface & netral (Mode Terang)
  static const Color background = Color(0xFFF7FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // Warna inti langsung dari logo PassPlay
  static const Color logoBlue = Color(0xFF02AFEB);
  static const Color logoOrange = Color(0xFFFD692B);
  static const Color logoYellow = Color(0xFFFEC409);

  // Aksen peran (kontras tinggi di mode terang)
  static const Color civilian = logoBlue; // biru langit logo
  static const Color civilianBg = Color(0xFFE6F7FE);

  static const Color undercover = logoOrange; // oranye koral logo
  static const Color undercoverBg = Color(0xFFFFF0E9);

  static const Color mrWhite = Color(0xFF475569); // slate terbaca di mode terang
  static const Color mrWhiteBg = Color(0xFFEFF3F8);

  static const Color spy = Color(0xFFE5A000); // kuning emas kontras dari #FEC409
  static const Color spyBg = Color(0xFFFFF8DC);

  // Warna fun tambahan untuk variasi kartu game
  static const Color success = Color(0xFF10B981); // hijau mint segar
  static const Color successBg = Color(0xFFECFDF5);
  static const Color purple = Color(0xFF8B5CF6); // ungu ceria
  static const Color purpleBg = Color(0xFFF3E8FF);
  static const Color pink = Color(0xFFEC4899); // pink ceria
  static const Color pinkBg = Color(0xFFFCE7F3);

  // Status & aksi utama
  static const Color danger = Color(0xFFEF4444);
  static const Color primary = logoBlue;
  static const Color secondary = logoOrange;

  /// Helper tipografi `JetBrains Mono` untuk angka, timer, dan label peran.
  static TextStyle mono({
    double size = 14,
    FontWeight weight = FontWeight.w600,
    Color color = textPrimary,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static ThemeData get lightTheme {
    final baseTextTheme = ThemeData.light().textTheme;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: secondary,
        tertiary: logoYellow,
        error: danger,
        surface: surface,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textPrimary,
      ),
      textTheme: baseTextTheme.apply(
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: mono(
          size: 18,
          weight: FontWeight.w700,
          color: textPrimary,
          letterSpacing: 0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          backgroundColor: surface,
          side: const BorderSide(color: border, width: 1.5),
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: const TextStyle(color: textMuted),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: textPrimary,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
    );
  }

  /// Dipertahankan sebagai alias ke [lightTheme] agar kompatibel dengan referensi lama.
  static ThemeData get darkTheme => lightTheme;
}
