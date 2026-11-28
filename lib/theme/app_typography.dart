import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Typography — intentionally compact & sophisticated.
///
/// Target users are 20s–40s, so we avoid oversized "learner app" type.
/// Base body sits at 14, meta at 12, and the in-chat suggestion text is the
/// smallest readable tier (12.5) so the ladder never shouts over the message.
class AppType {
  AppType._();

  static TextTheme build(TextTheme base) {
    final jakarta = GoogleFonts.plusJakartaSansTextTheme(base);
    return jakarta.copyWith(
      // Hero / display (onboarding) — editorial serif (Hinge signature).
      displaySmall: _serif(30, FontWeight.w600, AppColors.ink, height: 1.1, spacing: -0.4),
      // Screen titles — serif for an editorial feel (Latin); KO falls back.
      headlineSmall: _serif(23, FontWeight.w600, AppColors.ink, height: 1.12, spacing: -0.2),
      titleLarge: _serif(19, FontWeight.w600, AppColors.ink, height: 1.18, spacing: -0.1),
      // Card titles / names — serif.
      titleMedium: _serif(16.5, FontWeight.w600, AppColors.ink, height: 1.2),
      titleSmall: _f(13.5, FontWeight.w600, AppColors.ink, height: 1.3),
      // Body.
      bodyLarge: _f(14.5, FontWeight.w500, AppColors.ink, height: 1.45),
      bodyMedium: _f(14, FontWeight.w400, AppColors.inkSoft, height: 1.5),
      bodySmall: _f(12.5, FontWeight.w400, AppColors.inkSoft, height: 1.45),
      // Labels / meta / chips.
      labelLarge: _f(13.5, FontWeight.w600, AppColors.ink, spacing: 0.1),
      labelMedium: _f(12, FontWeight.w600, AppColors.inkSoft, spacing: 0.2),
      labelSmall: _f(11, FontWeight.w600, AppColors.inkFaint, spacing: 0.3),
    );
  }

  static TextStyle _f(
    double size,
    FontWeight weight,
    Color color, {
    double? height,
    double spacing = 0,
  }) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: spacing,
      );

  /// Editorial serif (Fraunces) — Hinge-like display & names. Latin glyphs use
  /// the serif; CJK gracefully falls back to the platform sans.
  static TextStyle _serif(
    double size,
    FontWeight weight,
    Color color, {
    double? height,
    double spacing = 0,
  }) =>
      GoogleFonts.fraunces(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: spacing,
      );

  /// Public serif helper for person names / editorial accents.
  static TextStyle serif(
    double size, {
    FontWeight weight = FontWeight.w600,
    Color color = AppColors.ink,
    double? height,
    double spacing = 0,
  }) =>
      _serif(size, weight, color, height: height, spacing: spacing);

  // Convenience styles used directly in widgets.
  static TextStyle micro = GoogleFonts.plusJakartaSans(
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.4,
    color: AppColors.inkFaint,
  );

  static TextStyle eyebrow = GoogleFonts.plusJakartaSans(
    fontSize: 11,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.4,
    color: AppColors.inkFaint,
  );
}
