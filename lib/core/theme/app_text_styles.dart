import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

/// Centralized Outfit typography styles (Handoff V2.1 Section 4 - LOCKED).
abstract final class AppTextStyles {
  static TextStyle pageTitle({
    Color color = AppColors.warmCream,
    double letterSpacing = 1.1,
  }) =>
      GoogleFonts.outfit(
        fontSize: 26,
        fontWeight: FontWeight.w800,
        color: color,
        letterSpacing: letterSpacing,
        height: 1.08,
      );

  static TextStyle sectionHeading({
    Color color = AppColors.warmCream,
    double letterSpacing = 0.8,
  }) =>
      GoogleFonts.outfit(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: letterSpacing,
        height: 1.15,
      );

  static TextStyle componentHeading({
    Color color = AppColors.warmCream,
    double letterSpacing = 0.3,
  }) =>
      GoogleFonts.outfit(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: letterSpacing,
        height: 1.2,
      );

  static TextStyle primaryButton({
    Color color = AppColors.actionGoldText,
    double letterSpacing = 0.5,
  }) =>
      GoogleFonts.outfit(
        fontSize: 15.5,
        fontWeight: FontWeight.w800,
        color: color,
        letterSpacing: letterSpacing,
        height: 1.1,
      );

  static TextStyle secondaryButton({
    Color color = AppColors.warmCream,
    double letterSpacing = 0.2,
  }) =>
      GoogleFonts.outfit(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: letterSpacing,
        height: 1.1,
      );

  static TextStyle body({
    Color color = AppColors.warmCream,
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.3,
  }) =>
      GoogleFonts.outfit(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        height: height,
      );

  static TextStyle metadata({
    Color color = AppColors.mutedBlue,
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w500,
  }) =>
      GoogleFonts.outfit(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        height: 1.2,
      );

  static TextStyle navLabel({
    Color color = AppColors.mutedBlue,
    FontWeight fontWeight = FontWeight.w500,
  }) =>
      GoogleFonts.outfit(
        fontSize: 11,
        fontWeight: fontWeight,
        color: color,
        height: 1.15,
      );
}
