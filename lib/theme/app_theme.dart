import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// سمتا التطبيق: داكن افتراضيًا، وفاتح اختياري، بالألوان المعتمدة.
abstract final class AppTheme {
  static final ThemeData dark = _buildDarkTheme();
  static final ThemeData light = _buildLightTheme();

  static ThemeData _buildDarkTheme() {
    const ColorScheme baseScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.gold,
      onPrimary: AppColors.deepGreen,
      secondary: AppColors.gold,
      onSecondary: AppColors.deepGreen,
      error: Color(0xFFFFB4AB),
      onError: Color(0xFF690005),
      surface: AppColors.deepGreen,
      onSurface: AppColors.cream,
    );
    final ColorScheme scheme = baseScheme.copyWith(
      primaryContainer: AppColors.emerald,
      onPrimaryContainer: AppColors.ivory,
      secondaryContainer: AppColors.forestGreen,
      onSecondaryContainer: AppColors.cream,
      tertiary: AppColors.gold,
      onTertiary: AppColors.deepGreen,
      onSurfaceVariant: const Color(0xFFD8D0BE),
      outline: AppColors.gold,
      outlineVariant: const Color(0xFF335247),
      surfaceContainerLowest: AppColors.deepGreen,
      surfaceContainerLow: AppColors.deepGreen,
      surfaceContainer: AppColors.forestGreen,
      surfaceContainerHigh: AppColors.forestGreen,
      surfaceContainerHighest: const Color(0xFF22443A),
    );
    return _baseTheme(scheme);
  }

  static ThemeData _buildLightTheme() {
    const ColorScheme baseScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.emerald,
      onPrimary: AppColors.ivory,
      secondary: AppColors.bronze,
      onSecondary: AppColors.ivory,
      error: Color(0xFFBA1A1A),
      onError: Colors.white,
      surface: AppColors.lightSurface,
      onSurface: AppColors.deepGreen,
    );
    final ColorScheme scheme = baseScheme.copyWith(
      primaryContainer: const Color(0xFFDCEAE1),
      onPrimaryContainer: const Color(0xFF0B3A2C),
      secondaryContainer: const Color(0xFFF4E8D2),
      onSecondaryContainer: const Color(0xFF5C451A),
      tertiary: AppColors.bronze,
      onTertiary: AppColors.ivory,
      onSurfaceVariant: const Color(0xFF4E6058),
      outline: AppColors.bronze,
      outlineVariant: const Color(0xFFD6CDBA),
      surfaceContainerLowest: AppColors.lightSurfaceContainerLowest,
      surfaceContainerLow: AppColors.lightSurfaceContainerLow,
      surfaceContainer: AppColors.lightSurfaceContainer,
      surfaceContainerHigh: AppColors.lightSurfaceContainerHigh,
      surfaceContainerHighest: AppColors.lightSurfaceContainerHighest,
    );
    return _baseTheme(scheme);
  }

  static ThemeData _baseTheme(ColorScheme scheme) {
    final ThemeData base = ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      iconTheme: IconThemeData(color: scheme.onSurface),
      dividerColor: scheme.outlineVariant,
    );
  }
}
