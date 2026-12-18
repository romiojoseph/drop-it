import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_field_tokens.dart';
import '../theme/app_spacing.dart';
import 'app_hover_tap.dart';

enum AppButtonVariant {
  primary,
  secondary,
  tertiary,
  danger,
  dangerSecondary,
  surface,
}

enum AppButtonSize { small, medium, large }

/// Desktop-styled button built with [MouseRegion], [AnimatedContainer], and
/// [ContinuousRectangleBorder], with all visual tokens exposed directly.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.child,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size,
    this.loading = false,
    this.width,
    this.height,
    this.padding,
    this.borderRadius,
    this.fontSize,
    this.iconSize,
    this.iconGap,
    this.backgroundColor,
    this.hoverBackgroundColor,
    this.textColor,
    this.borderColor,
    this.hoverBorderColor,
  }) : icon = null,
       label = null;

  const AppButton.icon({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size,
    this.loading = false,
    this.width,
    this.height,
    this.padding,
    this.borderRadius,
    this.fontSize,
    this.iconSize,
    this.iconGap,
    this.backgroundColor,
    this.hoverBackgroundColor,
    this.textColor,
    this.borderColor,
    this.hoverBorderColor,
  }) : child = null;

  const AppButton.outlined({
    Key? key,
    required Widget child,
    VoidCallback? onPressed,
    AppButtonSize? size,
    bool loading = false,
    double? width,
    double? height,
    EdgeInsetsGeometry? padding,
    BorderRadius? borderRadius,
    double? fontSize,
    Color? backgroundColor,
    Color? hoverBackgroundColor,
    Color? textColor,
    Color? borderColor,
    Color? hoverBorderColor,
  }) : this(
         key: key,
         child: child,
         onPressed: onPressed,
         variant: AppButtonVariant.secondary,
         size: size,
         loading: loading,
         width: width,
         height: height,
         padding: padding,
         borderRadius: borderRadius,
         fontSize: fontSize,
         backgroundColor: backgroundColor,
         hoverBackgroundColor: hoverBackgroundColor,
         textColor: textColor,
         borderColor: borderColor,
         hoverBorderColor: hoverBorderColor,
       );

  const AppButton.outlinedIcon({
    Key? key,
    required Widget icon,
    required Widget label,
    VoidCallback? onPressed,
    AppButtonSize? size,
    bool loading = false,
    double? width,
    double? height,
    EdgeInsetsGeometry? padding,
    BorderRadius? borderRadius,
    double? fontSize,
    double? iconSize,
    double? iconGap,
    Color? backgroundColor,
    Color? hoverBackgroundColor,
    Color? textColor,
    Color? borderColor,
    Color? hoverBorderColor,
  }) : this.icon(
         key: key,
         icon: icon,
         label: label,
         onPressed: onPressed,
         variant: AppButtonVariant.secondary,
         size: size,
         loading: loading,
         width: width,
         height: height,
         padding: padding,
         borderRadius: borderRadius,
         fontSize: fontSize,
         iconSize: iconSize,
         iconGap: iconGap,
         backgroundColor: backgroundColor,
         hoverBackgroundColor: hoverBackgroundColor,
         textColor: textColor,
         borderColor: borderColor,
         hoverBorderColor: hoverBorderColor,
       );

  const AppButton.dangerOutlinedIcon({
    Key? key,
    required Widget icon,
    required Widget label,
    VoidCallback? onPressed,
    AppButtonSize? size,
    bool loading = false,
    double? width,
    double? height,
    EdgeInsetsGeometry? padding,
    BorderRadius? borderRadius,
    double? fontSize,
    double? iconSize,
    double? iconGap,
  }) : this.icon(
         key: key,
         icon: icon,
         label: label,
         onPressed: onPressed,
         variant: AppButtonVariant.dangerSecondary,
         size: size,
         loading: loading,
         width: width,
         height: height,
         padding: padding,
         borderRadius: borderRadius,
         fontSize: fontSize,
         iconSize: iconSize,
         iconGap: iconGap,
       );

  const AppButton.surfaceIcon({
    Key? key,
    required Widget icon,
    required Widget label,
    VoidCallback? onPressed,
    AppButtonSize? size,
    bool loading = false,
    double? width,
    double? height,
    EdgeInsetsGeometry? padding,
    BorderRadius? borderRadius,
    double? fontSize,
    double? iconSize,
    double? iconGap,
  }) : this.icon(
         key: key,
         icon: icon,
         label: label,
         onPressed: onPressed,
         variant: AppButtonVariant.surface,
         size: size,
         loading: loading,
         width: width,
         height: height,
         padding: padding,
         borderRadius: borderRadius,
         fontSize: fontSize,
         iconSize: iconSize,
         iconGap: iconGap,
       );

  const AppButton.text({
    Key? key,
    required Widget child,
    VoidCallback? onPressed,
    AppButtonSize? size,
    bool loading = false,
    double? width,
    double? height,
    EdgeInsetsGeometry? padding,
    BorderRadius? borderRadius,
    double? fontSize,
    Color? textColor,
  }) : this(
         key: key,
         child: child,
         onPressed: onPressed,
         variant: AppButtonVariant.tertiary,
         size: size,
         loading: loading,
         width: width,
         height: height,
         padding: padding,
         borderRadius: borderRadius,
         fontSize: fontSize,
         textColor: textColor,
       );

  const AppButton.textIcon({
    Key? key,
    required Widget icon,
    required Widget label,
    VoidCallback? onPressed,
    AppButtonSize? size,
    bool loading = false,
    double? width,
    double? height,
    EdgeInsetsGeometry? padding,
    BorderRadius? borderRadius,
    double? fontSize,
    double? iconSize,
    double? iconGap,
  }) : this.icon(
         key: key,
         icon: icon,
         label: label,
         onPressed: onPressed,
         variant: AppButtonVariant.tertiary,
         size: size,
         loading: loading,
         width: width,
         height: height,
         padding: padding,
         borderRadius: borderRadius,
         fontSize: fontSize,
         iconSize: iconSize,
         iconGap: iconGap,
       );

  const AppButton.danger({
    Key? key,
    required Widget child,
    VoidCallback? onPressed,
    AppButtonSize? size,
    bool loading = false,
    double? width,
    double? height,
    EdgeInsetsGeometry? padding,
    BorderRadius? borderRadius,
    double? fontSize,
    Color? backgroundColor,
    Color? textColor,
  }) : this(
         key: key,
         child: child,
         onPressed: onPressed,
         variant: AppButtonVariant.danger,
         size: size,
         loading: loading,
         width: width,
         height: height,
         padding: padding,
         borderRadius: borderRadius,
         fontSize: fontSize,
         backgroundColor: backgroundColor,
         textColor: textColor,
       );

  const AppButton.dangerOutlined({
    Key? key,
    required Widget child,
    VoidCallback? onPressed,
    AppButtonSize? size,
    bool loading = false,
    double? width,
    double? height,
    EdgeInsetsGeometry? padding,
    BorderRadius? borderRadius,
    double? fontSize,
  }) : this(
         key: key,
         child: child,
         onPressed: onPressed,
         variant: AppButtonVariant.dangerSecondary,
         size: size,
         loading: loading,
         width: width,
         height: height,
         padding: padding,
         borderRadius: borderRadius,
         fontSize: fontSize,
       );

  final Widget? child;
  final Widget? icon;
  final Widget? label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize? size;
  final bool loading;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final double? fontSize;
  final double? iconSize;
  final double? iconGap;
  final Color? backgroundColor;
  final Color? hoverBackgroundColor;
  final Color? textColor;
  final Color? borderColor;
  final Color? hoverBorderColor;

  @override
  Widget build(BuildContext context) {
    final effectiveSize = size ?? AppButtonSize.medium;
    final fieldSize = switch (effectiveSize) {
      AppButtonSize.small => AppFieldSize.small,
      AppButtonSize.medium => AppFieldSize.medium,
      AppButtonSize.large => AppFieldSize.large,
    };
    final effectiveHeight = height ?? AppFieldMetrics.height(fieldSize);
    final effectivePadding = padding ?? AppFieldMetrics.padding(fieldSize);
    final effectiveIconSize = iconSize ?? AppFieldMetrics.iconSize(fieldSize);
    final gap = iconGap ?? AppSpacing.xs;
    final baseTextStyle = AppFieldMetrics.textStyle(fieldSize);

    final scheme = _resolveScheme();
    final isDisabled = onPressed == null || loading;
    final contentWidget = child ?? label!;

    return SizedBox(
      width: width,
      height: effectiveHeight,
      child: AppHoverTap(
        enabled: !isDisabled,
        onTap: onPressed,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        decorationBuilder: (hovered, _) {
          final bgColor = isDisabled
              ? scheme.disabledBg
              : hovered
              ? (hoverBackgroundColor ?? scheme.hoverBg)
              : (backgroundColor ?? scheme.bg);
          final border = borderColor ?? scheme.border;
          final hoverBorder = hoverBorderColor ?? scheme.hoverBorder ?? border;
          final activeBorder = isDisabled
              ? border?.withValues(alpha: 0.45)
              : hovered
              ? hoverBorder
              : border;
          return ShapeDecoration(
            color: bgColor,
            shape: ContinuousRectangleBorder(
              borderRadius: borderRadius ?? BorderRadius.circular(18),
              side: activeBorder != null
                  ? BorderSide(color: activeBorder, width: 1.2)
                  : BorderSide.none,
            ),
          );
        },
        builder: (context, _, _) {
          final fgColor = isDisabled
              ? scheme.disabledFg
              : (textColor ?? scheme.fg);
          final leading = loading
              ? SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: fgColor,
                  ),
                )
              : icon;
          final shape = ContinuousRectangleBorder(
            borderRadius: borderRadius ?? BorderRadius.circular(18),
          );
          return Material(
            color: Colors.transparent,
            shape: shape,
            child: InkWell(
              onTap: isDisabled ? null : onPressed,
              mouseCursor: isDisabled
                  ? SystemMouseCursors.basic
                  : SystemMouseCursors.click,
              customBorder: shape,
              hoverColor: Colors.transparent,
              child: Padding(
                padding: effectivePadding,
                child: DefaultTextStyle(
                  // baseTextStyle already comes from AppTypography (Google Sans);
                  // re-applying GoogleFonts here only re-parsed the font family
                  // on every hover/press rebuild.
                  style: baseTextStyle.copyWith(
                    color: fgColor,
                    fontWeight: FontWeight.w600,
                    fontSize: fontSize,
                  ),
                  child: IconTheme.merge(
                    data: IconThemeData(
                      color: fgColor,
                      size: effectiveIconSize,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (leading != null) ...[leading, SizedBox(width: gap)],
                        Flexible(child: contentWidget),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  _ButtonPalette _resolveScheme() => switch (variant) {
    AppButtonVariant.primary => const _ButtonPalette(
      bg: AppColors.primary9,
      hoverBg: AppColors.primary10,
      disabledBg: AppColors.neutral4,
      fg: AppColors.neutral1,
      disabledFg: AppColors.neutral8,
    ),
    AppButtonVariant.secondary => const _ButtonPalette(
      bg: Colors.transparent,
      hoverBg: AppColors.neutral4,
      disabledBg: Colors.transparent,
      fg: AppColors.neutral11,
      disabledFg: AppColors.neutral8,
      border: AppColors.neutral6,
      hoverBorder: AppColors.neutral8,
    ),
    AppButtonVariant.tertiary => const _ButtonPalette(
      bg: Colors.transparent,
      hoverBg: AppColors.neutral4,
      disabledBg: Colors.transparent,
      fg: AppColors.primary9,
      disabledFg: AppColors.neutral8,
    ),
    AppButtonVariant.danger => const _ButtonPalette(
      bg: AppColors.error,
      hoverBg: Color(0xFFDC2626),
      disabledBg: AppColors.neutral4,
      fg: AppColors.neutral1,
      disabledFg: AppColors.neutral8,
    ),
    AppButtonVariant.dangerSecondary => const _ButtonPalette(
      bg: Colors.transparent,
      hoverBg: Color(0x1AEF4444),
      disabledBg: Colors.transparent,
      fg: AppColors.error,
      disabledFg: AppColors.neutral8,
      border: AppColors.error,
      hoverBorder: AppColors.error,
    ),
    AppButtonVariant.surface => const _ButtonPalette(
      bg: AppColors.neutral3,
      hoverBg: AppColors.neutral4,
      disabledBg: AppColors.neutral2,
      fg: AppColors.neutral11,
      disabledFg: AppColors.neutral8,
      border: AppColors.neutral5,
      hoverBorder: AppColors.neutral7,
    ),
  };
}

class _ButtonPalette {
  const _ButtonPalette({
    required this.bg,
    required this.hoverBg,
    required this.disabledBg,
    required this.fg,
    required this.disabledFg,
    this.border,
    this.hoverBorder,
  });

  final Color bg;
  final Color hoverBg;
  final Color disabledBg;
  final Color fg;
  final Color disabledFg;
  final Color? border;
  final Color? hoverBorder;
}
