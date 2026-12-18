import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Shared label and error wrapper for [AppTextField], [AppTextArea], and
/// [AppDropdown].
class AppFieldShell extends StatelessWidget {
  const AppFieldShell({
    super.key,
    required this.child,
    this.labelText,
    this.errorText,
  });

  final Widget child;
  final String? labelText;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (labelText != null) ...[
          Text(
            labelText!,
            style: AppTypography.caption.copyWith(color: AppColors.neutral10),
          ),
          const SizedBox(height: AppSpacing.xxs),
        ],
        child,
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            errorText!,
            style: AppTypography.caption.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}

/// Reusable input container providing consistent default, hover, focus, and
/// error border states using [ContinuousRectangleBorder].
class AppInputContainer extends StatefulWidget {
  const AppInputContainer({
    super.key,
    required this.child,
    this.focusNode,
    this.height,
    this.padding,
    this.borderRadius,
    this.hasError = false,
    this.backgroundColor = AppColors.neutral3,
    this.borderColor = AppColors.neutral5,
    this.hoverBorderColor = AppColors.neutral7,
    this.focusBorderColor = AppColors.primary9,
    this.borderWidth = 1.5,
    this.onTap,
  });

  final Widget child;
  final FocusNode? focusNode;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final bool hasError;
  final Color backgroundColor;
  final Color borderColor;
  final Color hoverBorderColor;
  final Color focusBorderColor;
  final double borderWidth;
  final VoidCallback? onTap;

  /// Creates a borderless [InputDecoration] suitable for embedding inside
  /// [AppInputContainer].
  static InputDecoration flatDecoration({
    String? hintText,
    TextStyle? hintStyle,
    String? counterText,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: hintStyle,
      counterText: counterText,
      isDense: true,
      filled: false,
      contentPadding: EdgeInsets.zero,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
    );
  }

  @override
  State<AppInputContainer> createState() => _AppInputContainerState();
}

class _AppInputContainerState extends State<AppInputContainer> {
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode?.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(AppInputContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode != oldWidget.focusNode) {
      oldWidget.focusNode?.removeListener(_onFocusChange);
      widget.focusNode?.addListener(_onFocusChange);
    }
  }

  @override
  void dispose() {
    widget.focusNode?.removeListener(_onFocusChange);
    super.dispose();
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isFocused = widget.focusNode?.hasFocus ?? false;

    final Color activeBorderColor;
    if (widget.hasError) {
      activeBorderColor = AppColors.error;
    } else if (isFocused) {
      activeBorderColor = widget.focusBorderColor;
    } else if (_isHovered) {
      activeBorderColor = widget.hoverBorderColor;
    } else {
      activeBorderColor = widget.borderColor;
    }

    return MouseRegion(
      cursor: SystemMouseCursors.text,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          widget.focusNode?.requestFocus();
          widget.onTap?.call();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: widget.height,
          padding: widget.padding,
          decoration: ShapeDecoration(
            color: widget.backgroundColor,
            shape: ContinuousRectangleBorder(
              borderRadius: widget.borderRadius ?? BorderRadius.circular(14),
              side: BorderSide(
                color: activeBorderColor,
                width: widget.borderWidth,
              ),
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
