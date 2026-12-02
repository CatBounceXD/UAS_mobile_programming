import 'package:material_ui/material_ui.dart';

class AppColors {
  const AppColors._();

  static const Color primaryPink = Color(0xFFE91E63);
  static const Color softPink = Color(0xFFFCE4EC);
  static const Color accentCoral = Color(0xFFFF4081);
  static const Color darkText = Color(0xFF1E1E1E);
  static const Color mutedText = Color(0xFF6E6E73);
  static const Color backgroundLight = Color(0xFFFFFBFD);
  static const Color cardSurface = Colors.white;
}

class AppTheme {
  const AppTheme._();

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryPink,
        primary: AppColors.primaryPink,
        secondary: AppColors.accentCoral,
        surface: AppColors.cardSurface,
      ),
      scaffoldBackgroundColor: AppColors.backgroundLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.darkText,
        elevation: 0,
        centerTitle: false,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryPink,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
