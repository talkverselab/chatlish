import 'package:flutter/material.dart';

/// talkverse — refined urban palette.
///
/// Concept: a sophisticated "city at dusk" feel — charcoal ink on cool
/// off-white, with a warm coral signal colour for connection/matching and a
/// teal signal colour for learning (the AI / expression-ladder side).
class AppColors {
  AppColors._();

  // Neutrals — Hinge-clean near-white with charcoals & hairlines.
  static const Color bg = Color(0xFFFCFCFD);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF3F3F5);
  static const Color line = Color(0xFFEAEAEC);
  static const Color lineSoft = Color(0xFFF2F2F4);

  // Ink — text.
  static const Color ink = Color(0xFF14161B); // primary text
  static const Color inkSoft = Color(0xFF5C6270); // secondary text
  static const Color inkFaint = Color(0xFF9AA1AD); // tertiary / meta
  static const Color inkOnDark = Color(0xFFF7F8FA);

  // Brand — connection (coral sunset).
  static const Color coral = Color(0xFFFF4D6D);
  static const Color coralDeep = Color(0xFFF5365C);
  static const Color coralSoft = Color(0xFFFFE8ED);

  // Brand — learning / AI (teal).
  static const Color teal = Color(0xFF11B5A6);
  static const Color tealDeep = Color(0xFF0E9D90);
  static const Color tealSoft = Color(0xFFDFF6F3);

  // Accent — premium / preferences (Hinge-like muted purple).
  static const Color indigo = Color(0xFF5B5BF0);
  static const Color indigoSoft = Color(0xFFEAEAFE);
  static const Color purple = Color(0xFF6C4DF2);
  static const Color purpleSoft = Color(0xFFEFEBFF);

  // Status.
  static const Color online = Color(0xFF2ECC71);
  static const Color warn = Color(0xFFF5A623);
  static const Color danger = Color(0xFFFF3B30);

  // City dusk gradient (hero / splash).
  static const List<Color> cityDusk = [
    Color(0xFF1B1F3B),
    Color(0xFF2E2347),
    Color(0xFF52324E),
  ];

  // Brand gradient (CTAs, ladder highlight).
  static const List<Color> brandSunset = [
    Color(0xFFFF6A5E),
    Color(0xFFFF4D6D),
    Color(0xFFFF3D8A),
  ];

  static const List<Color> learnGradient = [
    Color(0xFF18C7B6),
    Color(0xFF11B5A6),
    Color(0xFF0E9D90),
  ];

  // Subtle elevation shadow used across cards.
  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: const Color(0xFF1B1F2A).withValues(alpha: 0.06),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF14161B).withValues(alpha: 0.08),
          blurRadius: 30,
          offset: const Offset(0, 16),
        ),
      ];
}
