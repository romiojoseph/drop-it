import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_hover_tap.dart';
import 'app_input_container.dart';

/// Reusable search input field matching the [AppInputContainer] pattern.
class AppSearchField extends StatefulWidget {
  const AppSearchField({
    super.key,
    this.controller,
    this.focusNode,
    this.hint = 'Search...',
    this.onChanged,
    this.onCleared,
    this.width = 260,
    this.height = 32,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
    this.borderRadius,
    this.backgroundColor = AppColors.neutral3,
    this.borderColor = AppColors.neutral5,
    this.hoverBorderColor = AppColors.neutral7,
    this.focusBorderColor = AppColors.primary9,
    this.fontSize = 13,
    this.textColor = AppColors.neutral12,
    this.hintColor = AppColors.neutral9,
    this.iconSize = 16,
    this.iconColor = AppColors.neutral10,
    this.iconGap = AppSpacing.xs,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String hint;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onCleared;
  final double width;
  final double height;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;
  final Color backgroundColor;
  final Color borderColor;
  final Color hoverBorderColor;
  final Color focusBorderColor;
  final double fontSize;
  final Color textColor;
  final Color hintColor;
  final double iconSize;
  final Color iconColor;
  final double iconGap;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _createdController = false;
  bool _createdFocusNode = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _createdController = widget.controller == null;
    _focusNode = widget.focusNode ?? FocusNode();
    _createdFocusNode = widget.focusNode == null;
  }

  @override
  void didUpdateWidget(AppSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (_createdController) _controller.dispose();
      _controller = widget.controller ?? TextEditingController();
      _createdController = widget.controller == null;
    }
    if (widget.focusNode != oldWidget.focusNode) {
      if (_createdFocusNode) _focusNode.dispose();
      _focusNode = widget.focusNode ?? FocusNode();
      _createdFocusNode = widget.focusNode == null;
    }
  }

  @override
  void dispose() {
    if (_createdController) _controller.dispose();
    if (_createdFocusNode) _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      child: AppInputContainer(
        focusNode: _focusNode,
        height: widget.height,
        padding: widget.padding,
        borderRadius: widget.borderRadius,
        backgroundColor: widget.backgroundColor,
        borderColor: widget.borderColor,
        hoverBorderColor: widget.hoverBorderColor,
        focusBorderColor: widget.focusBorderColor,
        child: Row(
          children: [
            PhosphorIcon(
              PhosphorIconsRegular.magnifyingGlass,
              size: widget.iconSize,
              color: widget.iconColor,
            ),
            SizedBox(width: widget.iconGap),
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                onChanged: widget.onChanged,
                style: AppTypography.label.copyWith(
                  fontSize: widget.fontSize,
                  color: widget.textColor,
                ),
                cursorColor: AppColors.primary9,
                decoration: AppInputContainer.flatDecoration(
                  hintText: widget.hint,
                  hintStyle: AppTypography.label.copyWith(
                    fontSize: widget.fontSize,
                    color: widget.hintColor,
                  ),
                ),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (context, value, _) {
                if (value.text.isEmpty) return const SizedBox.shrink();
                return AppHoverTap(
                  onTap: () {
                    _controller.clear();
                    widget.onChanged?.call('');
                    widget.onCleared?.call();
                  },
                  child: PhosphorIcon(
                    PhosphorIconsRegular.x,
                    size: widget.iconSize - 2,
                    color: widget.iconColor,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
