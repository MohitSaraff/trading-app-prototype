import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const up = Color(0xFF2EBD85);
  static const down = Color(0xFFF6465D);
  static const background = Color(0xFF0E1116);
  static const surface = Color(0xFF171B22);
  static const outline = Color(0xFF262C36);
  static const muted = Color(0xFF8B94A3);

  /// Green for gains, red for losses, muted for flat.
  static Color forSign(int value) =>
      value > 0 ? up : (value < 0 ? down : muted);
}

/// Fixed-width digits, so a changing price never shifts its neighbours.
const tabularFigures = [FontFeature.tabularFigures()];

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF4C8DFF),
    brightness: Brightness.dark,
    surface: AppColors.surface,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    dividerTheme: const DividerThemeData(
      color: AppColors.outline,
      space: 1,
      thickness: 1,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      height: 64,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.outline),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
