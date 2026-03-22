// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import 'app_typography.dart';
import 'design_tokens.dart';

class SparrowAppTheme {
  static ThemeData get darkTheme {
    final ThemeData base = ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      platform: TargetPlatform.iOS,
      typography: Typography.material2021(
        platform: TargetPlatform.iOS,
        colorScheme: const ColorScheme.dark(),
      ),
    );
    final TextTheme textTheme = SparrowTypography.build(base.textTheme);

    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      colorScheme: base.colorScheme.copyWith(
        brightness: Brightness.dark,
        primary: SparrowColors.cyan,
        secondary: SparrowColors.emerald,
        surface: const Color(0xFF08172F),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: SparrowColors.foreground,
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: Colors.white.withOpacity(0.08),
        selectedColor: Colors.white.withOpacity(0.16),
        side: const BorderSide(color: SparrowColors.border),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: SparrowColors.foreground,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: SparrowColors.foreground,
          textStyle: textTheme.labelMedium,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          textStyle: textTheme.labelMedium,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}
