import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_field_tokens.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_hover_tap.dart';

/// Desktop-styled toggle switch with hover, active, and disabled states.
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.subtitle,
    this.size = AppFieldSize.medium,
    this.activeColor = AppColors.primary9,
    this.inactiveColor = AppColors.neutral4,
    this.thumbColor = AppColors.neutral12,
    this.activeThumbColor = AppColors.neutral1,
    this.borderColor = AppColors.neutral6,
    this.activeBorderColor,
    this.hoverBorderColor = AppColors.neutral8,
    this.borderWidth = 1.0,
    this.thumbBorderColor,
    this.thumbBorderWidth = 1.0,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget? label;
  final Widget? subtitle;
  final AppFieldSize size;
  final Color activeColor;
  final Color inactiveColor;
  final Color thumbColor;
  final Color activeThumbColor;
  final Color borderColor;
  final Color? activeBorderColor;
  final Color hoverBorderColor;
  final double borderWidth;
  final Color? thumbBorderColor;
  final double thumbBorderWidth;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    final onTap = enabled ? () => onChanged!(!value) : null;
    final (trackW, trackH, thumbSize) = switch (size) {
      AppFieldSize.small => (32.0, 18.0, 12.0),
      AppFieldSize.medium => (38.0, 22.0, 16.0),
      AppFieldSize.large => (44.0, 26.0, 20.0),
    };

    Widget buildToggle(bool hovered) => AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: trackW,
      height: trackH,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: value ? activeColor : inactiveColor,
        borderRadius: BorderRadius.circular(trackH / 2),
        border: Border.all(
          width: borderWidth,
          color: value
              ? (activeBorderColor ?? activeColor)
              : hovered && enabled
              ? hoverBorderColor
              : borderColor,
        ),
      ),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: thumbSize,
          height: thumbSize,
          decoration: BoxDecoration(
            color: value ? activeThumbColor : thumbColor,
            shape: BoxShape.circle,
            border: thumbBorderColor != null
                ? Border.all(color: thumbBorderColor!, width: thumbBorderWidth)
                : null,
          ),
        ),
      ),
    );

    if (label == null && subtitle == null) {
      return AppHoverTap(
        onTap: onTap,
        builder: (_, hovered, _) => buildToggle(hovered),
      );
    }

    return AppHoverTap(
      onTap: onTap,
      builder: (_, hovered, _) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (label != null)
                  DefaultTextStyle(
                    style: AppTypography.label.copyWith(
                      color: enabled ? AppColors.neutral12 : AppColors.neutral8,
                    ),
                    child: label!,
                  ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  DefaultTextStyle(
                    style: AppTypography.caption.copyWith(
                      color: AppColors.neutral10,
                    ),
                    child: subtitle!,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          buildToggle(hovered),
        ],
      ),
    );
  }
}

/// Row-based switch tile with hover state and leading/trailing control placement.
class AppSwitchTile extends StatelessWidget {
  const AppSwitchTile({
    super.key,
    required this.value,
    required this.onChanged,
    this.title,
    this.subtitle,
    this.size = AppFieldSize.medium,
    this.controlAffinity = ListTileControlAffinity.trailing,
    this.contentPadding,
    this.dense,
    this.activeColor = AppColors.primary9,
    this.inactiveColor = AppColors.neutral4,
    this.thumbColor = AppColors.neutral12,
    this.activeThumbColor = AppColors.neutral1,
    this.borderColor = AppColors.neutral6,
    this.activeBorderColor,
    this.hoverBorderColor = AppColors.neutral8,
    this.borderWidth = 1.0,
    this.thumbBorderColor,
    this.thumbBorderWidth = 1.0,
    this.hoverColor,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget? title;
  final Widget? subtitle;
  final AppFieldSize size;
  final ListTileControlAffinity controlAffinity;
  final EdgeInsetsGeometry? contentPadding;
  final bool? dense;
  final Color activeColor;
  final Color inactiveColor;
  final Color thumbColor;
  final Color activeThumbColor;
  final Color borderColor;
  final Color? activeBorderColor;
  final Color hoverBorderColor;
  final double borderWidth;
  final Color? thumbBorderColor;
  final double thumbBorderWidth;
  final Color? hoverColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    final isDense = dense ?? (size == AppFieldSize.small);
    final leadingControl = controlAffinity == ListTileControlAffinity.leading;

    final toggle = AppSwitch(
      value: value,
      onChanged: onChanged,
      size: size,
      activeColor: activeColor,
      inactiveColor: inactiveColor,
      thumbColor: thumbColor,
      activeThumbColor: activeThumbColor,
      borderColor: borderColor,
      activeBorderColor: activeBorderColor,
      hoverBorderColor: hoverBorderColor,
      borderWidth: borderWidth,
      thumbBorderColor: thumbBorderColor,
      thumbBorderWidth: thumbBorderWidth,
    );

    final textColumn = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            DefaultTextStyle(
              style: AppTypography.label.copyWith(
                color: enabled ? AppColors.neutral12 : AppColors.neutral8,
              ),
              child: title!,
            ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            DefaultTextStyle(
              style: AppTypography.caption.copyWith(color: AppColors.neutral10),
              child: subtitle!,
            ),
          ],
        ],
      ),
    );

    return AppHoverTap(
      onTap: enabled ? () => onChanged!(!value) : null,
      padding:
          contentPadding ??
          EdgeInsets.symmetric(
            vertical: isDense ? AppSpacing.xxs : AppSpacing.xs,
          ),
      decorationBuilder: (hovered, _) => ShapeDecoration(
        color: hovered && enabled
            ? (hoverColor ?? AppColors.neutral4.withValues(alpha: 0.3))
            : Colors.transparent,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      child: Row(
        children: leadingControl
            ? [toggle, const SizedBox(width: AppSpacing.sm), textColumn]
            : [textColumn, const SizedBox(width: AppSpacing.sm), toggle],
      ),
    );
  }
}
