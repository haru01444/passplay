import 'package:material_ui/material_ui.dart';

/// Centralized color tokens for PASSPLAY Visual Design System V1.0 & Handoff V2.1.
abstract final class AppColors {
  // Core palette (LOCKED)
  static const Color midnightBlue = Color(0xFF102D50);
  static const Color deepNavy = Color(0xFF0C1E35);
  static const Color surfaceBlue = Color(0xFF193B60);
  static const Color brandCyan = Color(0xFF25B5EB);
  static const Color brandOrange = Color(0xFFFF873D);
  static const Color actionGold = Color(0xFFFFD052);
  static const Color warmCream = Color(0xFFFFF0D1);
  static const Color mutedBlue = Color(0xFFA9BCD4);
  static const Color goldDepth = Color(0xFFB88321);

  // Derived matte surface/edge helpers (PENDING refinement against device screenshots)
  static const Color surfaceBlueLight = Color(0xFF224D7A);
  static const Color surfaceBlueDark = Color(0xFF122C4A);
  static const Color surfaceEdge = Color(0xFF2F5E8E);
  static const Color actionGoldLight = Color(0xFFFFDF7A);
  static const Color actionGoldText = midnightBlue;
  static const Color brandOrangeLight = Color(0xFFFFA56B);
  static const Color brandOrangeDepth = Color(0xFFC4561A);
}

/// Configurable per-game frame palette for [PpGameCardFrame] (V2.1 Section 18).
/// Frame geometry stays global; colors are supplied as data per game.
@immutable
class GameCardFrameTheme {
  const GameCardFrameTheme({
    required this.frameBase,
    required this.frameAccent,
    required this.facetHighlight,
    required this.innerShade,
  });

  final Color frameBase;
  final Color frameAccent;
  final Color facetHighlight;
  final Color innerShade;

  /// LOCKED reference frame for UNDERCOVER (Warm Cream + Orange accents).
  static const GameCardFrameTheme undercover = GameCardFrameTheme(
    frameBase: AppColors.warmCream,
    frameAccent: AppColors.brandOrange,
    facetHighlight: Color(0xFFFFBE5C),
    innerShade: Color(0xFFD68D45),
  );

  /// Provisional fallback derived from each game's existing color until
  /// per-game final palettes are approved by the product owner (PENDING).
  factory GameCardFrameTheme.provisionalFrom(Color baseColor, Color accent) {
    return GameCardFrameTheme(
      frameBase: Color.lerp(baseColor, Colors.white, 0.32) ?? baseColor,
      frameAccent: accent,
      facetHighlight: Color.lerp(accent, Colors.white, 0.28) ?? accent,
      innerShade: Color.lerp(baseColor, Colors.black, 0.32) ?? baseColor,
    );
  }
}
