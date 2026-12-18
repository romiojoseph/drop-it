import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_hover_tap.dart';

enum AppChipSize { small, medium, large }

enum AppBadgeVariant { neutral, primary, info, success, warning, error }

/// Desktop-styled single-select choice chip.
class AppChoiceChip extends StatelessWidget {
  const AppChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.size = AppChipSize.medium,
    this.padding,
    this.borderRadius,
    this.backgroundColor,
    this.selectedBackgroundColor,
    this.hoverBackgroundColor,
    this.borderColor,
    this.selectedBorderColor,
    this.textColor,
    this.selectedTextColor,
  });

  final Widget label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final AppChipSize size;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final Color? selectedBackgroundColor;
  final Color? hoverBackgroundColor;
  final Color? borderColor;
  final Color? selectedBorderColor;
  final Color? textColor;
  final Color? selectedTextColor;

  @override
  Widget build(BuildContext context) {
    return _AppChipBase(
      label: label,
      selected: selected,
      onTap: onSelected == null ? null : () => onSelected!(!selected),
      size: size,
      padding: padding,
      borderRadius: borderRadius,
      backgroundColor: backgroundColor,
      selectedBackgroundColor: selectedBackgroundColor,
      hoverBackgroundColor: hoverBackgroundColor,
      borderColor: borderColor,
      selectedBorderColor: selectedBorderColor,
      textColor: textColor,
      selectedTextColor: selectedTextColor,
    );
  }
}

/// Desktop-styled action chip.
class AppActionChip extends StatelessWidget {
  const AppActionChip({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = AppChipSize.medium,
    this.avatar,
    this.padding,
    this.borderRadius,
    this.iconGap,
    this.backgroundColor,
    this.hoverBackgroundColor,
    this.borderColor,
    this.textColor,
  });

  final Widget label;
  final VoidCallback? onPressed;
  final AppChipSize size;
  final Widget? avatar;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final double? iconGap;
  final Color? backgroundColor;
  final Color? hoverBackgroundColor;
  final Color? borderColor;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return _AppChipBase(
      label: label,
      selected: false,
      onTap: onPressed,
      size: size,
      leading: avatar,
      padding: padding,
      borderRadius: borderRadius,
      iconGap: iconGap,
      backgroundColor: backgroundColor,
      hoverBackgroundColor: hoverBackgroundColor,
      borderColor: borderColor,
      textColor: textColor,
    );
  }
}

class _AppChipBase extends StatelessWidget {
  const _AppChipBase({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.size,
    this.leading,
    this.padding,
    this.borderRadius,
    this.iconGap,
    this.backgroundColor,
    this.selectedBackgroundColor,
    this.hoverBackgroundColor,
    this.borderColor,
    this.selectedBorderColor,
    this.textColor,
    this.selectedTextColor,
  });

  final Widget label;
  final bool selected;
  final VoidCallback? onTap;
  final AppChipSize size;
  final Widget? leading;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final double? iconGap;
  final Color? backgroundColor;
  final Color? selectedBackgroundColor;
  final Color? hoverBackgroundColor;
  final Color? borderColor;
  final Color? selectedBorderColor;
  final Color? textColor;
  final Color? selectedTextColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final effectivePadding =
        padding ??
        switch (size) {
          AppChipSize.small => const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: 3,
          ),
          AppChipSize.medium => const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xxs,
          ),
          AppChipSize.large => const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
        };

    final fg = selected
        ? (selectedTextColor ?? AppColors.primary12)
        : (textColor ?? AppColors.neutral11);

    return AppHoverTap(
      onTap: onTap,
      padding: effectivePadding,
      decorationBuilder: (hovered, _) {
        final bg = selected
            ? (selectedBackgroundColor ?? AppColors.primary9)
            : hovered && enabled
            ? (hoverBackgroundColor ?? AppColors.neutral4)
            : (backgroundColor ?? AppColors.neutral3);

        final border = selected
            ? (selectedBorderColor ?? AppColors.primary9)
            : hovered && enabled
            ? AppColors.neutral7
            : (borderColor ?? AppColors.neutral5);

        return ShapeDecoration(
          color: bg,
          shape: ContinuousRectangleBorder(
            borderRadius: borderRadius ?? BorderRadius.circular(14),
            side: BorderSide(color: border),
          ),
        );
      },
      child: DefaultTextStyle(
        style: AppTypography.label.copyWith(color: fg),
        child: IconTheme.merge(
          data: IconThemeData(color: fg, size: _iconSizeFor(size)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[
                leading!,
                SizedBox(width: iconGap ?? AppSpacing.xxs),
              ],
              label,
            ],
          ),
        ),
      ),
    );
  }
}

/// Static semantic badge pill with customizable colors, padding, and icon gap.
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.variant = AppBadgeVariant.neutral,
    this.size = AppChipSize.small,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.padding,
    this.borderRadius,
    this.fontSize,
    this.iconSize,
    this.iconGap,
  });

  final String label;
  final AppBadgeVariant variant;
  final AppChipSize size;
  final Object? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? borderColor;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final double? fontSize;
  final double? iconSize;
  final double? iconGap;

  @override
  Widget build(BuildContext context) {
    final (defaultBackground, defaultForeground) = switch (variant) {
      AppBadgeVariant.neutral => (AppColors.neutral4, AppColors.neutral11),
      AppBadgeVariant.primary => (AppColors.primary12, AppColors.primary4),
      AppBadgeVariant.info => (
        AppColors.secondary.withValues(alpha: 0.24),
        AppColors.info,
      ),
      AppBadgeVariant.success => (
        AppColors.success.withValues(alpha: 0.15),
        AppColors.success,
      ),
      AppBadgeVariant.warning => (
        AppColors.warning.withValues(alpha: 0.15),
        AppColors.warning,
      ),
      AppBadgeVariant.error => (
        AppColors.error.withValues(alpha: 0.15),
        AppColors.error,
      ),
    };
    final defaultPadding = switch (size) {
      AppChipSize.small => const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      AppChipSize.medium => const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      AppChipSize.large => const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
    };
    final foreground = foregroundColor ?? defaultForeground;
    final badgeIcon = icon;

    return Container(
      padding: padding ?? defaultPadding,
      decoration: ShapeDecoration(
        color: backgroundColor ?? defaultBackground,
        shape: ContinuousRectangleBorder(
          borderRadius: borderRadius ?? BorderRadius.circular(16),
          side: borderColor == null
              ? BorderSide.none
              : BorderSide(color: borderColor!),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (badgeIcon != null) ...[
            PhosphorIcon(
              badgeIcon,
              size: iconSize ?? _iconSizeFor(size),
              color: foreground,
            ),
            SizedBox(width: iconGap ?? AppSpacing.xxs),
          ],
          Text(
            label,
            textHeightBehavior: const TextHeightBehavior(
              applyHeightToFirstAscent: false,
              applyHeightToLastDescent: false,
            ),
            style: AppTypography.label.copyWith(
              color: foreground,
              fontSize: fontSize,
            ),
          ),
        ],
      ),
    );
  }
}

double _iconSizeFor(AppChipSize size) => switch (size) {
  AppChipSize.small => 12,
  AppChipSize.medium => 14,
  AppChipSize.large => 16,
};
