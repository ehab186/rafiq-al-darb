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
      surface: AppColors.ivory,
      onSurface: AppColors.deepGreen,
    );
    final ColorScheme scheme = baseScheme.copyWith(
      primaryContainer: AppColors.cream,
      onPrimaryContainer: AppColors.deepGreen,
      secondaryContainer: AppColors.cream,
      onSecondaryContainer: AppColors.deepGreen,
      tertiary: AppColors.bronze,
      onTertiary: AppColors.ivory,
      onSurfaceVariant: const Color(0xFF4F6159),
      outline: AppColors.bronze,
      outlineVariant: const Color(0xFFD9CEB9),
      surfaceContainerLowest: AppColors.ivory,
      surfaceContainerLow: AppColors.ivory,
      surfaceContainer: AppColors.cream,
      surfaceContainerHigh: AppColors.cream,
      surfaceContainerHighest: const Color(0xFFECE4D5),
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
