import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_hover_tap.dart';

/// Reusable physical keyboard keycap badge (e.g. `Ctrl`, `K`, `D`).
class AppKeyBadge extends StatelessWidget {
  const AppKeyBadge({
    super.key,
    required this.keyLabel,
    this.fontSize = 11,
    this.padding = const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
    this.margin = const EdgeInsets.symmetric(horizontal: 1.5),
    this.backgroundColor = AppColors.neutral3,
    this.borderColor = AppColors.neutral6,
    this.shadowColor = AppColors.neutral1,
    this.textColor = AppColors.neutral11,
    this.borderRadius = 5.0,
  });

  final String keyLabel;
  final double fontSize;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color backgroundColor;
  final Color borderColor;
  final Color shadowColor;
  final Color textColor;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            offset: const Offset(0, 1.5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Text(
        keyLabel,
        style: AppTypography.caption.copyWith(
          color: textColor,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          height: 1.1,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// Clickable keyboard shortcut indicator displaying an optional icon/label
/// alongside physical [AppKeyBadge] keycaps.
class AppShortcutBadge extends StatelessWidget {
  const AppShortcutBadge({
    super.key,
    required this.keys,
    this.icon,
    this.label,
    this.onTap,
    this.tooltip,
    this.height = 32,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
    this.gap = AppSpacing.xxs,
    this.backgroundColor = Colors.transparent,
    this.hoverBackgroundColor = AppColors.neutral3,
    this.borderColor = Colors.transparent,
    this.hoverBorderColor = AppColors.neutral5,
    this.textColor = AppColors.neutral10,
    this.hoverTextColor = AppColors.neutral12,
  });

  final List<String> keys;
  final Widget? icon;
  final String? label;
  final VoidCallback? onTap;
  final String? tooltip;
  final double height;
  final EdgeInsetsGeometry padding;
  final double gap;
  final Color backgroundColor;
  final Color hoverBackgroundColor;
  final Color borderColor;
  final Color hoverBorderColor;
  final Color textColor;
  final Color hoverTextColor;

  @override
  Widget build(BuildContext context) {
    Widget content = AppHoverTap(
      onTap: onTap,
      height: height,
      padding: padding,
      decorationBuilder: (hovered, _) => ShapeDecoration(
        color: hovered ? hoverBackgroundColor : backgroundColor,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: hovered ? hoverBorderColor : borderColor),
        ),
      ),
      builder: (context, hovered, _) {
        final activeColor = hovered ? hoverTextColor : textColor;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              IconTheme.merge(
                data: IconThemeData(size: 14, color: activeColor),
                child: icon!,
              ),
              SizedBox(width: gap),
            ],
            if (label != null) ...[
              Text(
                label!,
                style: AppTypography.caption.copyWith(
                  color: activeColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(width: gap + 2),
            ],
            for (var i = 0; i < keys.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: Text(
                    '+',
                    style: AppTypography.tagline.copyWith(
                      color: AppColors.neutral9,
                      fontSize: 10,
                    ),
                  ),
                ),
              AppKeyBadge(
                keyLabel: keys[i],
                borderColor: hovered ? AppColors.neutral7 : AppColors.neutral6,
              ),
            ],
          ],
        );
      },
    );

    if (tooltip != null) {
      content = Tooltip(message: tooltip!, child: content);
    }

    return content;
  }
}
