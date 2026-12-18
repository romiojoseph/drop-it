import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_field_tokens.dart';
import 'app_hover_tap.dart';

enum AppIconButtonVariant { neutral, primary, danger }

enum AppIconButtonSize { small, medium, large }

/// Desktop-styled icon button with hover, pressed, and selected states.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.variant = AppIconButtonVariant.neutral,
    this.size,
    this.iconSize,
    this.iconColor,
    this.hoverColor,
    this.hoverBackgroundColor,
    this.borderRadius,
    this.isSelected = false,
    this.selectedBackgroundColor,
    this.selectedColor,
    this.visualDensity,
  });

  final Widget icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final AppIconButtonVariant variant;
  final AppIconButtonSize? size;
  final double? iconSize;
  final Color? iconColor;
  final Color? hoverColor;
  final Color? hoverBackgroundColor;
  final BorderRadius? borderRadius;
  final bool isSelected;
  final Color? selectedBackgroundColor;
  final Color? selectedColor;
  final VisualDensity? visualDensity;

  @override
  Widget build(BuildContext context) {
    final fieldSize = switch (size) {
      AppIconButtonSize.small => AppFieldSize.small,
      AppIconButtonSize.medium => AppFieldSize.medium,
      AppIconButtonSize.large => AppFieldSize.large,
      null => AppFieldSize.small,
    };
    final dimension = AppFieldMetrics.height(fieldSize);
    final effectiveIconSize =
        iconSize ?? (size == null ? 18.0 : AppFieldMetrics.iconSize(fieldSize));

    final defaultColor =
        iconColor ??
        switch (variant) {
          AppIconButtonVariant.neutral => AppColors.neutral11,
          AppIconButtonVariant.primary => AppColors.primary9,
          AppIconButtonVariant.danger => AppColors.error,
        };

    Widget button = AppHoverTap(
      width: dimension,
      height: dimension,
      alignment: Alignment.center,
      onTap: onPressed,
      decorationBuilder: (hovered, pressed) {
        final bgColor = isSelected
            ? (selectedBackgroundColor ?? AppColors.neutral4)
            : (hovered || pressed)
            ? (hoverBackgroundColor ?? AppColors.neutral4)
            : Colors.transparent;
        return ShapeDecoration(
          color: bgColor,
          shape: ContinuousRectangleBorder(
            borderRadius: borderRadius ?? BorderRadius.circular(14),
          ),
        );
      },
      builder: (context, hovered, pressed) {
        final isHighlighted = hovered || pressed || isSelected;
        final fgColor = isSelected
            ? (selectedColor ?? AppColors.primary9)
            : isHighlighted
            ? (hoverColor ?? AppColors.neutral12)
            : defaultColor;
        return IconTheme.merge(
          data: IconThemeData(color: fgColor, size: effectiveIconSize),
          child: icon,
        );
      },
    );

    if (tooltip != null) {
      button = Tooltip(message: tooltip!, child: button);
    }

    return button;
  }
}
