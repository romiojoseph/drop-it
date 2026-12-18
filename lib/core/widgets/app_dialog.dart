import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

enum AppDialogSize { small, medium, large }

enum AppModalSize { small, medium, large }

/// Desktop-styled dialog container using [ContinuousRectangleBorder].
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    this.title,
    this.titleIcon,
    this.titleIconSpacing = AppSpacing.xs,
    this.titleStyle,
    this.titleColor,
    this.content,
    this.contentStyle,
    this.contentColor,
    this.actions,
    this.actionSpacing = AppSpacing.xs,
    this.scrollable = false,
    this.actionsAlignment,
    this.actionsPadding,
    this.contentPadding,
    this.insetPadding,
    this.titlePadding,
    this.padding,
    this.size,
    this.constraints,
    this.backgroundColor = AppColors.neutral2,
    this.borderColor = AppColors.neutral4,
    this.borderWidth = 2.0,
    this.borderRadius,
  });

  final Widget? title;
  final Widget? titleIcon;
  final double titleIconSpacing;
  final TextStyle? titleStyle;
  final Color? titleColor;
  final Widget? content;
  final TextStyle? contentStyle;
  final Color? contentColor;
  final List<Widget>? actions;
  final double actionSpacing;
  final bool scrollable;
  final MainAxisAlignment? actionsAlignment;
  final EdgeInsetsGeometry? actionsPadding;
  final EdgeInsetsGeometry? contentPadding;
  final EdgeInsets? insetPadding;
  final EdgeInsetsGeometry? titlePadding;
  final EdgeInsetsGeometry? padding;
  final AppDialogSize? size;
  final BoxConstraints? constraints;
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final maxWidth = switch (size) {
      AppDialogSize.small => 400.0,
      AppDialogSize.medium => 560.0,
      AppDialogSize.large => 720.0,
      null => 520.0,
    };

    Widget? body = content;
    if (body != null && scrollable) {
      body = SingleChildScrollView(child: body);
    }

    return _AppModalShell(
      maxWidth: maxWidth,
      constraints: constraints,
      insetPadding: insetPadding,
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      borderWidth: borderWidth,
      borderRadius: borderRadius,
      shadowAlpha: 0.35,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null || titleIcon != null)
              Padding(
                padding:
                    titlePadding ?? const EdgeInsets.only(bottom: AppSpacing.md),
                child: DefaultTextStyle(
                  style:
                      titleStyle ??
                      AppTypography.heading6.copyWith(
                        color:
                            titleColor ??
                            AppColors.neutral12.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w500,
                      ),
                  child: titleIcon != null && title != null
                      ? Row(
                          children: [
                            titleIcon!,
                            SizedBox(width: titleIconSpacing),
                            Expanded(child: title!),
                          ],
                        )
                      : (title ?? titleIcon!),
                ),
              ),
            if (body != null)
              Flexible(
                child: Padding(
                  padding: contentPadding ?? EdgeInsets.zero,
                  child: DefaultTextStyle(
                    style:
                        contentStyle ??
                        AppTypography.body.copyWith(
                          color: contentColor ?? AppColors.neutral11,
                        ),
                    child: body,
                  ),
                ),
              ),
            if (actions != null && actions!.isNotEmpty)
              Padding(
                padding:
                    actionsPadding ?? const EdgeInsets.only(top: AppSpacing.lg),
                child: Row(
                  mainAxisAlignment: actionsAlignment ?? MainAxisAlignment.end,
                  children: [
                    for (var i = 0; i < actions!.length; i++) ...[
                      if (i > 0) SizedBox(width: actionSpacing),
                      actions![i],
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Desktop-styled custom modal shell (used by command & domain palettes).
class AppModal extends StatelessWidget {
  const AppModal({
    super.key,
    required this.child,
    this.size,
    this.constraints,
    this.alignment,
    this.insetPadding,
    this.backgroundColor = AppColors.neutral2,
    this.borderColor = AppColors.neutral4,
    this.borderWidth = 2.0,
    this.borderRadius,
  });

  final Widget child;
  final AppModalSize? size;
  final BoxConstraints? constraints;
  final AlignmentGeometry? alignment;
  final EdgeInsets? insetPadding;
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final maxWidth = switch (size) {
      AppModalSize.small => 420.0,
      AppModalSize.medium => 560.0,
      AppModalSize.large => 720.0,
      null => 560.0,
    };

    return _AppModalShell(
      maxWidth: maxWidth,
      constraints: constraints,
      alignment: alignment,
      insetPadding: insetPadding,
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      borderWidth: borderWidth,
      borderRadius: borderRadius,
      shadowAlpha: 0.4,
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _AppModalShell extends StatelessWidget {
  const _AppModalShell({
    required this.maxWidth,
    required this.backgroundColor,
    required this.borderColor,
    required this.borderWidth,
    required this.shadowAlpha,
    required this.child,
    this.constraints,
    this.alignment,
    this.insetPadding,
    this.borderRadius,
    this.clipBehavior = Clip.none,
  });

  final double maxWidth;
  final BoxConstraints? constraints;
  final AlignmentGeometry? alignment;
  final EdgeInsets? insetPadding;
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final BorderRadius? borderRadius;
  final double shadowAlpha;
  final Clip clipBehavior;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(24);
    final shape = ContinuousRectangleBorder(
      borderRadius: radius,
      side: BorderSide(color: borderColor, width: borderWidth),
    );

    return _BlurredModalBackdrop(
      child: Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        shape: ContinuousRectangleBorder(borderRadius: radius),
        clipBehavior: Clip.antiAlias,
        alignment: alignment,
        insetPadding: insetPadding ?? const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: constraints ?? BoxConstraints(maxWidth: maxWidth),
          child: Container(
            clipBehavior: clipBehavior,
            decoration: ShapeDecoration(
              color: backgroundColor,
              shape: shape,
              shadows: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: shadowAlpha),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Material(color: Colors.transparent, child: child),
          ),
        ),
      ),
    );
  }
}

class _BlurredModalBackdrop extends StatelessWidget {
  const _BlurredModalBackdrop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
            child: ColoredBox(color: Colors.black.withValues(alpha: 0.48)),
          ),
        ),
        child,
      ],
    );
  }
}
