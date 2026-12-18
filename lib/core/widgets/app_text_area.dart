import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_field_tokens.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_input_container.dart';

/// Multi-line text input wrapped in [AppInputContainer] with flat styling.
class AppTextArea extends StatefulWidget {
  const AppTextArea({
    super.key,
    this.controller,
    this.focusNode,
    this.decoration = const InputDecoration(),
    this.variant = AppFieldVariant.outline,
    this.size = AppFieldSize.medium,
    this.autofocus = false,
    this.enabled,
    this.minLines = 3,
    this.maxLines = 6,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.keyboardType = TextInputType.multiline,
    this.textInputAction,
    this.maxLength,
    this.readOnly = false,
    this.style,
    this.inputFormatters,
    this.padding,
    this.borderRadius,
    this.backgroundColor,
    this.borderColor,
    this.hoverBorderColor,
    this.focusBorderColor,
    this.hasError = false,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final InputDecoration decoration;
  final AppFieldVariant variant;
  final AppFieldSize size;
  final bool autofocus;
  final bool? enabled;
  final int minLines;
  final int? maxLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final GestureTapCallback? onTap;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final int? maxLength;
  final bool readOnly;
  final TextStyle? style;
  final List<TextInputFormatter>? inputFormatters;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? hoverBorderColor;
  final Color? focusBorderColor;
  final bool hasError;

  @override
  State<AppTextArea> createState() => _AppTextAreaState();
}

class _AppTextAreaState extends State<AppTextArea> {
  FocusNode? _ownedFocusNode;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  @override
  void dispose() {
    _ownedFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectivePadding =
        widget.padding ??
        const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        );
    final bgColor =
        widget.backgroundColor ?? AppFieldPalette.bg(widget.variant);
    final bColor =
        widget.borderColor ?? AppFieldPalette.border(widget.variant);

    final effectiveMinLines =
        widget.maxLines != null && widget.minLines > widget.maxLines!
        ? widget.maxLines!
        : widget.minLines;

    return AppFieldShell(
      labelText: widget.decoration.labelText,
      errorText: widget.decoration.errorText,
      child: AppInputContainer(
        focusNode: _focusNode,
        padding: effectivePadding,
        borderRadius: widget.borderRadius,
        hasError: widget.hasError || widget.decoration.errorText != null,
        backgroundColor: bgColor,
        borderColor: bColor,
        hoverBorderColor: widget.hoverBorderColor ?? AppColors.neutral7,
        focusBorderColor: widget.focusBorderColor ?? AppColors.primary9,
        child: TextField(
          controller: widget.controller,
          focusNode: _focusNode,
          autofocus: widget.autofocus,
          enabled: widget.enabled,
          minLines: effectiveMinLines,
          maxLines: widget.maxLines,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          onTap: widget.onTap,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          maxLength: widget.maxLength,
          readOnly: widget.readOnly,
          style:
              widget.style ??
              AppTypography.caption.copyWith(color: AppColors.neutral12),
          cursorColor: AppColors.primary9,
          inputFormatters: widget.inputFormatters,
          decoration: AppInputContainer.flatDecoration(
            hintText: widget.decoration.hintText,
            hintStyle:
                widget.decoration.hintStyle ??
                AppTypography.caption.copyWith(color: AppColors.neutral9),
            counterText: widget.decoration.counterText,
          ),
        ),
      ),
    );
  }
}
