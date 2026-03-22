import 'package:flutter/material.dart';

import 'design_tokens.dart';

class SparrowTextStyles {
  static TextStyle eyebrow(
    BuildContext context, {
    Color color = SparrowColors.textMuted,
  }) {
    return (Theme.of(context).textTheme.labelSmall ?? const TextStyle())
        .copyWith(
          color: color,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.28,
        );
  }

  static TextStyle supporting(
    BuildContext context, {
    Color color = SparrowColors.textMuted,
    FontWeight weight = FontWeight.w500,
  }) {
    return (Theme.of(context).textTheme.bodySmall ?? const TextStyle())
        .copyWith(
          color: color,
          fontWeight: weight,
          letterSpacing: 0.04,
          height: 1.32,
        );
  }

  static TextStyle caption(
    BuildContext context, {
    Color color = SparrowColors.textMuted,
    FontWeight weight = FontWeight.w600,
  }) {
    return (Theme.of(context).textTheme.labelSmall ?? const TextStyle())
        .copyWith(
          color: color,
          fontWeight: weight,
          letterSpacing: 0.12,
          height: 1.12,
        );
  }

  static TextStyle pillLabel(
    BuildContext context, {
    Color color = SparrowColors.foreground,
    FontWeight weight = FontWeight.w700,
  }) {
    return (Theme.of(context).textTheme.labelSmall ?? const TextStyle())
        .copyWith(color: color, fontWeight: weight, letterSpacing: 0.16);
  }

  static TextStyle chartAxis(
    BuildContext context, {
    Color color = SparrowColors.textMuted,
  }) {
    return (Theme.of(context).textTheme.labelSmall ?? const TextStyle())
        .copyWith(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.08,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
  }

  static TextStyle amountDisplay(
    BuildContext context, {
    Color color = SparrowColors.foreground,
  }) {
    return (Theme.of(context).textTheme.displaySmall ?? const TextStyle())
        .copyWith(
          color: color,
          fontSize: 28,
          height: 1.1,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
  }

  static TextStyle amountTitle(
    BuildContext context, {
    Color color = SparrowColors.foreground,
  }) {
    return (Theme.of(context).textTheme.titleLarge ?? const TextStyle())
        .copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.12,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
  }

  static TextStyle amountCompact(
    BuildContext context, {
    Color color = SparrowColors.foreground,
  }) {
    return (Theme.of(context).textTheme.titleMedium ?? const TextStyle())
        .copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.08,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
  }
}
