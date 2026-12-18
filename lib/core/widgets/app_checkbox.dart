import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/app_colors.dart';
import '../theme/app_field_tokens.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_hover_tap.dart';

/// Desktop-styled checkbox with hover, active, and disabled states.
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.subtitle,
    this.size = AppFieldSize.medium,
    this.activeColor = AppColors.primary9,
    this.checkColor = AppColors.neutral1,
    this.borderColor = AppColors.neutral6,
    this.hoverBorderColor = AppColors.neutral8,
    this.backgroundColor = AppColors.neutral3,
  });

  final bool value;
  final ValueChanged<bool?>? onChanged;
  final Widget? label;
  final Widget? subtitle;
  final AppFieldSize size;
  final Color activeColor;
  final Color checkColor;
  final Color borderColor;
  final Color hoverBorderColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    final boxSize = AppFieldMetrics.checkboxSize(size);
    final onTap = enabled ? () => onChanged!(!value) : null;

    Widget buildBox(bool hovered) => AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: boxSize,
      height: boxSize,
      decoration: ShapeDecoration(
        color: value ? activeColor : backgroundColor,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: value
                ? activeColor
                : hovered && enabled
                ? hoverBorderColor
                : borderColor,
            width: 1.5,
          ),
        ),
      ),
      alignment: Alignment.center,
      child: value
          ? PhosphorIcon(
              PhosphorIconsBold.check,
              size: boxSize - 5,
              color: checkColor,
            )
          : null,
    );

    if (label == null && subtitle == null) {
      return AppHoverTap(
        onTap: onTap,
        builder: (_, hovered, _) => buildBox(hovered),
      );
    }

    return AppHoverTap(
      onTap: onTap,
      builder: (_, hovered, _) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: subtitle != null
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          buildBox(hovered),
          const SizedBox(width: AppSpacing.xs),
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
        ],
      ),
    );
  }
}

/// Row-based checkbox tile with hover state and leading/trailing control placement.
class AppCheckboxTile extends StatelessWidget {
  const AppCheckboxTile({
    super.key,
    required this.value,
    required this.onChanged,
    this.title,
    this.subtitle,
    this.size = AppFieldSize.medium,
    this.controlAffinity = ListTileControlAffinity.platform,
    this.contentPadding,
    this.dense,
    this.activeColor = AppColors.primary9,
    this.hoverColor,
  });

  final bool value;
  final ValueChanged<bool?>? onChanged;
  final Widget? title;
  final Widget? subtitle;
  final AppFieldSize size;
  final ListTileControlAffinity controlAffinity;
  final EdgeInsetsGeometry? contentPadding;
  final bool? dense;
  final Color activeColor;
  final Color? hoverColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    final trailing = controlAffinity == ListTileControlAffinity.trailing;

    final checkbox = AppCheckbox(
      value: value,
      onChanged: onChanged,
      size: size,
      activeColor: activeColor,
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
          const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xxs,
          ),
      decorationBuilder: (hovered, _) => ShapeDecoration(
        color: hovered && enabled
            ? (hoverColor ?? AppColors.neutral4.withValues(alpha: 0.4))
            : Colors.transparent,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      child: Row(
        children: trailing
            ? [textColumn, const SizedBox(width: AppSpacing.sm), checkbox]
            : [checkbox, const SizedBox(width: AppSpacing.sm), textColumn],
      ),
    );
  }
}
