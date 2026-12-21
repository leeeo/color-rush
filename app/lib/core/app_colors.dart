import 'package:flutter/material.dart';
import 'package:leeeo_app_core/leeeo_app_core.dart';

import '../game/game_logic.dart';

/// Brand palette - keep in sync with website/style.css.
abstract final class AppColors {
  static const Color background = Color(0xFF12131A);
  static const Color surface = Color(0xFF1C1E28);
  static const Color text = Color(0xFFF1F2F6);
  static const Color textDim = Color(0xFF8A8F9E);
  static const Color correct = Color(0xFF2ED573);
  static const Color wrong = Color(0xFFFF4757);

  static const Color red = Color(0xFFFF4757);
  static const Color blue = Color(0xFF3D9BFF);
  static const Color green = Color(0xFF2ED573);
  static const Color yellow = Color(0xFFFFC048);
  static const Color purple = Color(0xFFA55EEA);
  static const Color orange = Color(0xFFFF7F50);

  static const Color lightBackground = Color(0xFFF8F9FC);

  static Color of(GameColor c, [Brightness brightness = Brightness.dark]) {
    if (brightness == Brightness.light) {
      return switch (c) {
        GameColor.red => const Color(0xFF8B2D43),
        GameColor.blue => const Color(0xFF104A7E),
        GameColor.green => const Color(0xFF0C7E58),
        GameColor.yellow => const Color(0xFF857018),
        GameColor.purple => const Color(0xFF340F5D),
        GameColor.orange => const Color(0xFF5E310C),
      };
    }
    return switch (c) {
      GameColor.red => red,
      GameColor.blue => blue,
      GameColor.green => green,
      GameColor.yellow => yellow,
      GameColor.purple => purple,
      GameColor.orange => orange,
    };
  }

  static ThemeData theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: dark ? background : lightBackground,
      colorScheme: ColorScheme.fromSeed(
        seedColor: green,
        brightness: brightness,
        primary: of(GameColor.green, brightness),
        onPrimary: dark ? background : Colors.white,
        error: of(GameColor.red, brightness),
        tertiary: of(GameColor.yellow, brightness),
        surface: dark ? surface : const Color(0xFFEDF0F6),
        onSurface: dark ? text : const Color(0xFF171922),
        onSurfaceVariant: dark ? textDim : const Color(0xFF4E5463),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// The shell follows the shared scale; gameplay still uses [theme].
  static ThemeData shellTheme(Brightness brightness) {
    final gameTheme = theme(brightness);
    return LeeeoTheme.build(
      LeeeoThemeConfig(
        lightScheme: gameTheme.colorScheme,
        darkScheme: gameTheme.colorScheme,
        customize: (base, _) => base.copyWith(
          scaffoldBackgroundColor: gameTheme.scaffoldBackgroundColor,
          dialogTheme: DialogThemeData(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(LeeeoRadius.large),
            ),
          ),
        ),
      ),
      brightness,
    );
  }
}
