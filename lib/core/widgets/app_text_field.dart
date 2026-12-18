import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_field_tokens.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_input_container.dart';

/// Single-line text input wrapped in [AppInputContainer] with flat styling.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.decoration = const InputDecoration(),
    this.variant = AppFieldVariant.outline,
    this.size = AppFieldSize.medium,
    this.autofocus = false,
    this.enabled,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.keyboardType,
    this.textInputAction,
    this.maxLength,
    this.obscureText = false,
    this.readOnly = false,
    this.style,
    this.inputFormatters,
    this.height,
    this.padding,
    this.borderRadius,
    this.backgroundColor,
    this.borderColor,
    this.hoverBorderColor,
    this.focusBorderColor,
    this.hasError = false,
    this.prefixIcon,
    this.suffixIcon,
    this.iconGap = AppSpacing.xs,
  });

  const AppTextField.filled({
    Key? key,
    TextEditingController? controller,
    FocusNode? focusNode,
    InputDecoration decoration = const InputDecoration(),
    AppFieldSize size = AppFieldSize.medium,
    bool autofocus = false,
    bool? enabled,
    int maxLines = 1,
    int? minLines,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
    GestureTapCallback? onTap,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    int? maxLength,
    bool obscureText = false,
    bool readOnly = false,
    TextStyle? style,
    List<TextInputFormatter>? inputFormatters,
  }) : this(
         key: key,
         controller: controller,
         focusNode: focusNode,
         decoration: decoration,
         variant: AppFieldVariant.filled,
         size: size,
         autofocus: autofocus,
         enabled: enabled,
         maxLines: maxLines,
         minLines: minLines,
         onChanged: onChanged,
         onSubmitted: onSubmitted,
         onTap: onTap,
         keyboardType: keyboardType,
         textInputAction: textInputAction,
         maxLength: maxLength,
         obscureText: obscureText,
         readOnly: readOnly,
         style: style,
         inputFormatters: inputFormatters,
       );

  const AppTextField.subtle({
    Key? key,
    TextEditingController? controller,
    FocusNode? focusNode,
    InputDecoration decoration = const InputDecoration(),
    AppFieldSize size = AppFieldSize.medium,
    bool autofocus = false,
    bool? enabled,
    int maxLines = 1,
    int? minLines,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
    GestureTapCallback? onTap,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    int? maxLength,
    bool obscureText = false,
    bool readOnly = false,
    TextStyle? style,
    List<TextInputFormatter>? inputFormatters,
  }) : this(
         key: key,
         controller: controller,
         focusNode: focusNode,
         decoration: decoration,
         variant: AppFieldVariant.subtle,
         size: size,
         autofocus: autofocus,
         enabled: enabled,
         maxLines: maxLines,
         minLines: minLines,
         onChanged: onChanged,
         onSubmitted: onSubmitted,
         onTap: onTap,
         keyboardType: keyboardType,
         textInputAction: textInputAction,
         maxLength: maxLength,
         obscureText: obscureText,
         readOnly: readOnly,
         style: style,
         inputFormatters: inputFormatters,
       );

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final InputDecoration decoration;
  final AppFieldVariant variant;
  final AppFieldSize size;
  final bool autofocus;
  final bool? enabled;
  final int maxLines;
  final int? minLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final GestureTapCallback? onTap;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int? maxLength;
  final bool obscureText;
  final bool readOnly;
  final TextStyle? style;
  final List<TextInputFormatter>? inputFormatters;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? hoverBorderColor;
  final Color? focusBorderColor;
  final bool hasError;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final double iconGap;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  FocusNode? _ownedFocusNode;

  FocusNode get _focusNode => widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  @override
  void dispose() {
    _ownedFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveHeight = widget.height ?? AppFieldMetrics.height(widget.size);
    final effectivePadding =
        widget.padding ?? AppFieldMetrics.padding(widget.size);
    final bgColor =
        widget.backgroundColor ?? AppFieldPalette.bg(widget.variant);
    final bColor =
        widget.borderColor ?? AppFieldPalette.border(widget.variant);

    final leading = widget.prefixIcon ?? widget.decoration.prefixIcon;
    final trailing = widget.suffixIcon ?? widget.decoration.suffixIcon;

    return AppFieldShell(
      labelText: widget.decoration.labelText,
      errorText: widget.decoration.errorText,
      child: AppInputContainer(
        focusNode: _focusNode,
        height: widget.maxLines == 1 ? effectiveHeight : null,
        padding: effectivePadding,
        borderRadius: widget.borderRadius,
        hasError: widget.hasError || widget.decoration.errorText != null,
        backgroundColor: bgColor,
        borderColor: bColor,
        hoverBorderColor: widget.hoverBorderColor ?? AppColors.neutral7,
        focusBorderColor: widget.focusBorderColor ?? AppColors.primary9,
        child: Row(
          children: [
            if (leading != null) ...[
              IconTheme.merge(
                data: const IconThemeData(
                  size: 16,
                  color: AppColors.neutral10,
                ),
                child: leading,
              ),
              SizedBox(width: widget.iconGap),
            ],
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                autofocus: widget.autofocus,
                enabled: widget.enabled,
                maxLines: widget.maxLines,
                minLines: widget.minLines,
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
                onTap: widget.onTap,
                keyboardType: widget.keyboardType,
                textInputAction: widget.textInputAction,
                maxLength: widget.maxLength,
                obscureText: widget.obscureText,
                readOnly: widget.readOnly,
                style:
                    widget.style ??
                    AppTypography.label.copyWith(color: AppColors.neutral12),
                cursorColor: AppColors.primary9,
                inputFormatters: widget.inputFormatters,
                decoration: AppInputContainer.flatDecoration(
                  hintText: widget.decoration.hintText,
                  hintStyle:
                      widget.decoration.hintStyle ??
                      AppTypography.label.copyWith(color: AppColors.neutral9),
                  counterText: widget.decoration.counterText,
                ),
              ),
            ),
            if (trailing != null) ...[
              SizedBox(width: widget.iconGap),
              IconTheme.merge(
                data: const IconThemeData(
                  size: 16,
                  color: AppColors.neutral10,
                ),
                child: trailing,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
