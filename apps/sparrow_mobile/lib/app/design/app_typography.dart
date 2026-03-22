import 'package:flutter/material.dart';

import 'design_tokens.dart';

class SparrowTypography {
  static const String primaryFontNote =
      'Mobile uses the iOS system text stack with San Francisco geometry so the app reads like a native iPhone product.';

  static TextTheme build(TextTheme base) {
    return base
        .copyWith(
          displaySmall: _style(
            base.displaySmall,
            size: 34,
            height: 1.08,
            weight: FontWeight.w700,
            letterSpacing: 0.35,
          ),
          headlineMedium: _style(
            base.headlineMedium,
            size: 28,
            height: 1.12,
            weight: FontWeight.w700,
            letterSpacing: 0.36,
          ),
          headlineSmall: _style(
            base.headlineSmall,
            size: 22,
            height: 1.16,
            weight: FontWeight.w700,
            letterSpacing: 0.35,
          ),
          titleLarge: _style(
            base.titleLarge,
            size: 20,
            height: 1.2,
            weight: FontWeight.w600,
            letterSpacing: 0.38,
          ),
          titleMedium: _style(
            base.titleMedium,
            size: 17,
            height: 1.24,
            weight: FontWeight.w600,
            letterSpacing: -0.41,
          ),
          titleSmall: _style(
            base.titleSmall,
            size: 15,
            height: 1.27,
            weight: FontWeight.w600,
            letterSpacing: -0.24,
          ),
          bodyLarge: _style(
            base.bodyLarge,
            size: 17,
            height: 1.3,
            weight: FontWeight.w400,
            letterSpacing: -0.41,
          ),
          bodyMedium: _style(
            base.bodyMedium,
            size: 15,
            height: 1.33,
            weight: FontWeight.w400,
            letterSpacing: -0.24,
          ),
          bodySmall: _style(
            base.bodySmall,
            size: 13,
            height: 1.3,
            weight: FontWeight.w400,
            letterSpacing: -0.08,
          ),
          labelLarge: _style(
            base.labelLarge,
            size: 13,
            height: 1.12,
            weight: FontWeight.w600,
            letterSpacing: -0.08,
          ),
          labelMedium: _style(
            base.labelMedium,
            size: 12,
            height: 1.14,
            weight: FontWeight.w600,
            letterSpacing: 0.0,
          ),
          labelSmall: _style(
            base.labelSmall,
            size: 11,
            height: 1.08,
            weight: FontWeight.w600,
            letterSpacing: 0.06,
          ),
        )
        .apply(
          bodyColor: SparrowColors.foreground,
          displayColor: SparrowColors.foreground,
        );
  }

  static TextStyle _style(
    TextStyle? base, {
    required double size,
    required double height,
    required FontWeight weight,
    required double letterSpacing,
  }) {
    return (base ?? const TextStyle()).copyWith(
      fontSize: size,
      height: height,
      fontWeight: weight,
      letterSpacing: letterSpacing,
    );
  }
}
