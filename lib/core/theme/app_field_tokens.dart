import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Visual treatment shared by every App form control.
enum AppFieldVariant { outline, filled, subtle }

/// Sizing scale shared by every App form control.
enum AppFieldSize { small, medium, large }

/// Shared size metrics for form inputs, dropdowns, buttons, and icon buttons.
class AppFieldMetrics {
  AppFieldMetrics._();

  static double height(AppFieldSize size) => switch (size) {
    AppFieldSize.small => 32.0,
    AppFieldSize.medium => 40.0,
    AppFieldSize.large => 48.0,
  };

  static EdgeInsetsGeometry padding(AppFieldSize size) => switch (size) {
    AppFieldSize.small => const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
    AppFieldSize.medium => const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
    ),
    AppFieldSize.large => const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
  };

  static double iconSize(AppFieldSize size) => switch (size) {
    AppFieldSize.small => 16.0,
    AppFieldSize.medium => 18.0,
    AppFieldSize.large => 20.0,
  };

  static TextStyle textStyle(AppFieldSize size) => switch (size) {
    AppFieldSize.small => AppTypography.caption,
    AppFieldSize.medium => AppTypography.label,
    AppFieldSize.large => AppTypography.body,
  };

  static double checkboxSize(AppFieldSize size) => switch (size) {
    AppFieldSize.small => 16.0,
    AppFieldSize.medium => 18.0,
    AppFieldSize.large => 20.0,
  };
}

/// Shared background and border colors by [AppFieldVariant].
class AppFieldPalette {
  AppFieldPalette._();

  static Color bg(AppFieldVariant variant) => switch (variant) {
    AppFieldVariant.outline => AppColors.neutral3,
    AppFieldVariant.filled => AppColors.neutral4,
    AppFieldVariant.subtle => Colors.transparent,
  };

  static Color border(AppFieldVariant variant) => switch (variant) {
    AppFieldVariant.outline => AppColors.neutral5,
    AppFieldVariant.filled => Colors.transparent,
    AppFieldVariant.subtle => Colors.transparent,
  };
}
