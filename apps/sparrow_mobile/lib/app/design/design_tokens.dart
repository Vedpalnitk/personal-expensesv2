import 'package:flutter/material.dart';

enum GlassPanelTone { graphite, aurora, midnight, cobalt, sunset, rose }

class SparrowColors {
  static const Color backgroundTop = Color(0xFF051B3D);
  static const Color backgroundMid = Color(0xFF17377F);
  static const Color backgroundLow = Color(0xFF2365C5);
  static const Color backgroundAccent = Color(0xFF49DDFF);
  static const Color foreground = Color(0xFFF6FBFF);
  static const Color textMuted = Color(0xFF9ADFFF);
  static const Color border = Color.fromRGBO(255, 255, 255, 0.18);
  static const Color emerald = Color(0xFF6EE7B7);
  static const Color rose = Color(0xFFFDA4AF);
  static const Color cyan = Color(0xFF67E8F9);
  static const Color amber = Color(0xFFFCD34D);
  static const Color indigo = Color(0xFFA5B4FC);
}

class SparrowGradients {
  static const LinearGradient background = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      SparrowColors.backgroundTop,
      SparrowColors.backgroundMid,
      SparrowColors.backgroundLow,
      SparrowColors.backgroundAccent,
    ],
    stops: [0.0, 0.35, 0.68, 1.0],
  );

  static const RadialGradient topGlow = RadialGradient(
    center: Alignment(-0.72, -0.88),
    radius: 0.60,
    colors: [
      Color.fromRGBO(255, 255, 255, 0.32),
      Color.fromRGBO(255, 255, 255, 0.0),
    ],
  );

  static const RadialGradient warmGlow = RadialGradient(
    center: Alignment(0.88, -0.98),
    radius: 0.54,
    colors: [
      Color.fromRGBO(255, 198, 120, 0.22),
      Color.fromRGBO(255, 198, 120, 0.0),
    ],
  );

  static const RadialGradient coolGlow = RadialGradient(
    center: Alignment(-0.90, 0.82),
    radius: 0.66,
    colors: [
      Color.fromRGBO(85, 172, 255, 0.26),
      Color.fromRGBO(85, 172, 255, 0.0),
    ],
  );

  static LinearGradient panel(GlassPanelTone tone) {
    switch (tone) {
      case GlassPanelTone.graphite:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.fromRGBO(5, 12, 30, 0.95),
            Color.fromRGBO(15, 39, 78, 0.76),
          ],
        );
      case GlassPanelTone.aurora:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.fromRGBO(22, 78, 99, 0.88),
            Color.fromRGBO(56, 189, 248, 0.58),
            Color.fromRGBO(99, 102, 241, 0.68),
          ],
        );
      case GlassPanelTone.midnight:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.fromRGBO(255, 82, 168, 0.95),
            Color.fromRGBO(108, 99, 255, 0.84),
            Color.fromRGBO(20, 184, 166, 0.74),
          ],
        );
      case GlassPanelTone.cobalt:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.fromRGBO(15, 118, 255, 0.80),
            Color.fromRGBO(59, 130, 246, 0.58),
            Color.fromRGBO(14, 165, 233, 0.52),
          ],
        );
      case GlassPanelTone.sunset:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.fromRGBO(248, 113, 113, 0.84),
            Color.fromRGBO(251, 146, 60, 0.72),
            Color.fromRGBO(236, 72, 153, 0.66),
          ],
        );
      case GlassPanelTone.rose:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.fromRGBO(244, 114, 182, 0.86),
            Color.fromRGBO(236, 72, 153, 0.68),
            Color.fromRGBO(129, 140, 248, 0.62),
          ],
        );
    }
  }
}

class SparrowShadows {
  static List<BoxShadow> panel(GlassPanelTone tone) {
    final Color shadowColor = switch (tone) {
      GlassPanelTone.graphite => const Color.fromRGBO(2, 9, 28, 0.62),
      GlassPanelTone.aurora => const Color.fromRGBO(14, 165, 233, 0.30),
      GlassPanelTone.midnight => const Color.fromRGBO(54, 19, 84, 0.48),
      GlassPanelTone.cobalt => const Color.fromRGBO(8, 47, 73, 0.38),
      GlassPanelTone.sunset => const Color.fromRGBO(153, 27, 27, 0.34),
      GlassPanelTone.rose => const Color.fromRGBO(131, 24, 67, 0.28),
    };

    return [
      BoxShadow(
        color: shadowColor,
        blurRadius: 34,
        spreadRadius: 0,
        offset: const Offset(0, 16),
      ),
    ];
  }
}
