import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

class AppTheme {
  AppTheme._();

  static TextTheme _buildGoogleSansTextTheme([Color? textColor]) {
    final g = GoogleFonts.googleSansTextTheme();
    return TextTheme(
      displayLarge: g.displayLarge?.copyWith(color: textColor),
      displayMedium: g.displayMedium?.copyWith(color: textColor),
      displaySmall: g.displaySmall?.copyWith(color: textColor),
      headlineLarge: g.headlineLarge?.copyWith(color: textColor),
      headlineMedium: g.headlineMedium?.copyWith(color: textColor),
      headlineSmall: g.headlineSmall?.copyWith(color: textColor),
      titleLarge: g.titleLarge?.copyWith(color: textColor),
      titleMedium: g.titleMedium?.copyWith(color: textColor),
      titleSmall: g.titleSmall?.copyWith(color: textColor),
      bodyLarge: g.bodyLarge?.copyWith(color: textColor),
      bodyMedium: g.bodyMedium?.copyWith(color: textColor),
      bodySmall: g.bodySmall?.copyWith(color: textColor),
      labelLarge: g.labelLarge?.copyWith(color: textColor),
      labelMedium: g.labelMedium?.copyWith(color: textColor),
      labelSmall: g.labelSmall?.copyWith(color: textColor),
    );
  }

  static OutlineInputBorder _outlineBorder(Color color, {double width = 1.0}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.sm),
        borderSide: BorderSide(color: color, width: width),
      );

  static InputDecorationTheme _inputDecorationTheme() => InputDecorationTheme(
    filled: true,
    fillColor: AppColors.neutral3,
    hintStyle: AppTypography.body.copyWith(color: AppColors.neutral9),
    contentPadding: AppSpacing.paddingMd,
    border: _outlineBorder(AppColors.neutral5),
    enabledBorder: _outlineBorder(AppColors.neutral5),
    focusedBorder: _outlineBorder(AppColors.primary9, width: 1.5),
  );

  static DialogThemeData _dialogTheme() => DialogThemeData(
    backgroundColor: AppColors.neutral2,
    titleTextStyle: AppTypography.heading6.copyWith(color: AppColors.neutral12),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.md),
      side: const BorderSide(color: AppColors.neutral5),
    ),
  );

  static ElevatedButtonThemeData _buttonTheme() => ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary9,
      foregroundColor: AppColors.neutral1,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.sm),
      ),
      textStyle: AppTypography.label.copyWith(fontWeight: FontWeight.w600),
    ),
  );

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: GoogleFonts.googleSans().fontFamily,
      scaffoldBackgroundColor: AppColors.neutral1,
      canvasColor: AppColors.neutral2,
      cardColor: AppColors.neutral3,
      dividerColor: AppColors.neutral5,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary9,
        onPrimary: AppColors.neutral1,
        primaryContainer: AppColors.primary11,
        onPrimaryContainer: AppColors.primary3,
        secondary: AppColors.primary8,
        onSecondary: AppColors.neutral1,
        surface: AppColors.neutral2,
        onSurface: AppColors.neutral12,
        surfaceContainerHighest: AppColors.neutral4,
        error: AppColors.error,
        onError: AppColors.neutral1,
      ),
      textTheme: _buildGoogleSansTextTheme(AppColors.neutral12),
      inputDecorationTheme: _inputDecorationTheme(),
      dialogTheme: _dialogTheme(),
      elevatedButtonTheme: _buttonTheme(),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.neutral12,
          side: const BorderSide(color: AppColors.neutral6),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.sm),
          ),
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(AppColors.neutral7),
        trackColor: WidgetStateProperty.all(AppColors.neutral3),
        radius: const Radius.circular(AppSpacing.xs),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppColors.neutral2,
        selectedIconTheme: const IconThemeData(color: AppColors.primary9),
        unselectedIconTheme: const IconThemeData(color: AppColors.neutral9),
        selectedLabelTextStyle: AppTypography.label.copyWith(
          color: AppColors.primary9,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: AppTypography.label.copyWith(
          color: AppColors.neutral9,
        ),
      ),
    );
  }
}
