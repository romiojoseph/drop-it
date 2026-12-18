import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/app_colors.dart';
import '../theme/app_field_tokens.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_hover_tap.dart';
import 'app_input_container.dart';

/// Convenience item so callers never need raw DropdownMenuItem constructors.
class AppDropdownItem<T> extends DropdownMenuItem<T> {
  const AppDropdownItem({
    super.key,
    required super.value,
    required super.child,
    super.enabled = true,
  });
}

/// Action item for [AppMenuButton].
class AppMenuItem<T> {
  const AppMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.enabled = true,
  });

  final T value;
  final String label;
  final Object? icon;
  final bool enabled;
}

/// Desktop-styled dropdown select wrapped in [AppInputContainer] with
/// hover, focus, keyboard navigation, and an overlay menu.
class AppDropdown<T> extends StatefulWidget {
  const AppDropdown({
    super.key,
    required this.items,
    this.value,
    this.onChanged,
    this.decoration = const InputDecoration(),
    this.variant = AppFieldVariant.outline,
    this.size = AppFieldSize.medium,
    this.enabled = true,
    this.autofocus = false,
    this.hint,
    this.isExpanded = false,
    this.height,
    this.padding,
    this.borderRadius,
    this.backgroundColor,
    this.borderColor,
    this.hoverBorderColor,
    this.focusBorderColor,
    this.iconGap = AppSpacing.xs,
  });

  const AppDropdown.filled({
    Key? key,
    required List<DropdownMenuItem<T>> items,
    T? value,
    ValueChanged<T?>? onChanged,
    InputDecoration decoration = const InputDecoration(),
    AppFieldSize size = AppFieldSize.medium,
    bool enabled = true,
    bool autofocus = false,
    Widget? hint,
    bool isExpanded = false,
  }) : this(
         key: key,
         items: items,
         value: value,
         onChanged: onChanged,
         decoration: decoration,
         variant: AppFieldVariant.filled,
         size: size,
         enabled: enabled,
         autofocus: autofocus,
         hint: hint,
         isExpanded: isExpanded,
       );

  const AppDropdown.subtle({
    Key? key,
    required List<DropdownMenuItem<T>> items,
    T? value,
    ValueChanged<T?>? onChanged,
    InputDecoration decoration = const InputDecoration(),
    AppFieldSize size = AppFieldSize.medium,
    bool enabled = true,
    bool autofocus = false,
    Widget? hint,
    bool isExpanded = false,
  }) : this(
         key: key,
         items: items,
         value: value,
         onChanged: onChanged,
         decoration: decoration,
         variant: AppFieldVariant.subtle,
         size: size,
         enabled: enabled,
         autofocus: autofocus,
         hint: hint,
         isExpanded: isExpanded,
       );

  final List<DropdownMenuItem<T>> items;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final InputDecoration decoration;
  final AppFieldVariant variant;
  final AppFieldSize size;
  final bool enabled;
  final bool autofocus;
  final Widget? hint;
  final bool isExpanded;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? hoverBorderColor;
  final Color? focusBorderColor;
  final double iconGap;

  @override
  State<AppDropdown<T>> createState() => _AppDropdownState<T>();
}

class _AppDropdownState<T> extends State<AppDropdown<T>> {
  final OverlayPortalController _overlay = OverlayPortalController();
  final LayerLink _link = LayerLink();
  final FocusNode _focusNode = FocusNode();
  double _triggerWidth = 200;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _toggle() {
    if (!widget.enabled) return;
    if (_overlay.isShowing) {
      _overlay.hide();
    } else {
      final box = context.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize) {
        _triggerWidth = box.size.width;
      }
      _focusNode.requestFocus();
      _overlay.show();
    }
  }

  void _select(T? value) {
    _overlay.hide();
    widget.onChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final selectedItem = widget.items.cast<DropdownMenuItem<T>?>().firstWhere(
      (item) => item?.value == widget.value,
      orElse: () => null,
    );
    final display =
        selectedItem?.child ?? widget.hint ?? const SizedBox.shrink();

    final effectiveHeight =
        widget.height ?? AppFieldMetrics.height(widget.size);
    final effectivePadding =
        widget.padding ?? AppFieldMetrics.padding(widget.size);
    final bgColor =
        widget.backgroundColor ?? AppFieldPalette.bg(widget.variant);
    final bColor = widget.borderColor ?? AppFieldPalette.border(widget.variant);

    return AppFieldShell(
      labelText: widget.decoration.labelText,
      child: CompositedTransformTarget(
        link: _link,
        child: OverlayPortal(
          controller: _overlay,
          overlayChildBuilder: (context) => _DropdownOverlay(
            link: _link,
            width: _triggerWidth,
            onDismiss: _overlay.hide,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in widget.items)
                  _OverlayItemRow(
                    selected: item.value == widget.value,
                    enabled: item.enabled,
                    onTap: item.enabled ? () => _select(item.value) : null,
                    child: DefaultTextStyle(
                      style: AppTypography.label.copyWith(
                        color: item.value == widget.value
                            ? AppColors.primary11
                            : AppColors.neutral12,
                      ),
                      child: item.child,
                    ),
                  ),
              ],
            ),
          ),
          child: Focus(
            focusNode: _focusNode,
            autofocus: widget.autofocus,
            onKeyEvent: (_, event) {
              if (event is KeyDownEvent &&
                  event.logicalKey == LogicalKeyboardKey.escape &&
                  _overlay.isShowing) {
                _overlay.hide();
                return KeyEventResult.handled;
              }
              if (event is KeyDownEvent &&
                  (event.logicalKey == LogicalKeyboardKey.enter ||
                      event.logicalKey == LogicalKeyboardKey.space)) {
                _toggle();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: AppInputContainer(
              focusNode: _focusNode,
              height: effectiveHeight,
              padding: effectivePadding,
              borderRadius: widget.borderRadius,
              backgroundColor: bgColor,
              borderColor: bColor,
              hoverBorderColor: widget.hoverBorderColor ?? AppColors.neutral7,
              focusBorderColor: widget.focusBorderColor ?? AppColors.primary9,
              onTap: _toggle,
              child: Row(
                mainAxisSize: widget.isExpanded
                    ? MainAxisSize.max
                    : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: DefaultTextStyle(
                      style: AppTypography.label.copyWith(
                        color: selectedItem != null
                            ? AppColors.neutral12
                            : AppColors.neutral9,
                      ),
                      overflow: TextOverflow.ellipsis,
                      child: display,
                    ),
                  ),
                  SizedBox(width: widget.iconGap),
                  const PhosphorIcon(
                    PhosphorIconsRegular.caretDown,
                    size: 16,
                    color: AppColors.neutral10,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Desktop-styled action menu button with hover/click trigger and overlay panel.
class AppMenuButton<T> extends StatefulWidget {
  const AppMenuButton({
    super.key,
    required this.items,
    required this.onSelected,
    this.child,
    this.selectedValue,
    this.tooltip,
    this.menuWidth = 180,
    this.alignRight = false,
    this.triggerBuilder,
  });

  final List<AppMenuItem<T>> items;
  final ValueChanged<T> onSelected;
  final Widget? child;
  final T? selectedValue;
  final String? tooltip;
  final double menuWidth;
  final bool alignRight;

  /// Builds the trigger with the menu-toggle callback, so wrapped buttons keep
  /// their own hover/press feedback instead of being wrapped in IgnorePointer.
  final Widget Function(VoidCallback toggle)? triggerBuilder;

  @override
  State<AppMenuButton<T>> createState() => _AppMenuButtonState<T>();
}

class _AppMenuButtonState<T> extends State<AppMenuButton<T>> {
  final OverlayPortalController _overlay = OverlayPortalController();
  final LayerLink _link = LayerLink();

  void _toggle() {
    if (_overlay.isShowing) {
      _overlay.hide();
    } else {
      _overlay.show();
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget trigger = widget.triggerBuilder != null
        ? widget.triggerBuilder!(_toggle)
        : MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: _toggle,
              behavior: HitTestBehavior.opaque,
              child: widget.child ?? const SizedBox.shrink(),
            ),
          );

    if (widget.tooltip != null) {
      trigger = Tooltip(message: widget.tooltip!, child: trigger);
    }

    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _overlay,
        overlayChildBuilder: (context) => _DropdownOverlay(
          link: _link,
          width: widget.menuWidth,
          alignRight: widget.alignRight,
          onDismiss: _overlay.hide,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in widget.items)
                _OverlayItemRow(
                  selected:
                      widget.selectedValue != null &&
                      item.value == widget.selectedValue,
                  enabled: item.enabled,
                  onTap: item.enabled
                      ? () {
                          _overlay.hide();
                          widget.onSelected(item.value);
                        }
                      : null,
                  child: Row(
                    children: [
                      if (item.icon != null) ...[
                        PhosphorIcon(
                          item.icon!,
                          size: 16,
                          color: item.value == widget.selectedValue
                              ? AppColors.primary11
                              : AppColors.neutral11,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                      Expanded(
                        child: Text(
                          item.label,
                          style: AppTypography.label.copyWith(
                            color: item.value == widget.selectedValue
                                ? AppColors.neutral12
                                : AppColors.neutral11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        child: trigger,
      ),
    );
  }
}

class _DropdownOverlay extends StatelessWidget {
  const _DropdownOverlay({
    required this.link,
    required this.width,
    required this.onDismiss,
    required this.child,
    this.alignRight = false,
  });

  final LayerLink link;
  final double width;
  final VoidCallback onDismiss;
  final Widget child;
  final bool alignRight;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: onDismiss,
          ),
        ),
        CompositedTransformFollower(
          link: link,
          showWhenUnlinked: false,
          targetAnchor: alignRight
              ? Alignment.bottomRight
              : Alignment.bottomLeft,
          followerAnchor: alignRight ? Alignment.topRight : Alignment.topLeft,
          offset: const Offset(0, 4),
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: width,
              constraints: const BoxConstraints(maxHeight: 280),
              padding: const EdgeInsets.all(AppSpacing.xxs),
              decoration: ShapeDecoration(
                color: AppColors.neutral2,
                shape: ContinuousRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.neutral4),
                ),
                shadows: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: SingleChildScrollView(child: child),
            ),
          ),
        ),
      ],
    );
  }
}

class _OverlayItemRow extends StatelessWidget {
  const _OverlayItemRow({
    required this.selected,
    required this.enabled,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppHoverTap(
      enabled: enabled,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decorationBuilder: (hovered, _) => ShapeDecoration(
        color: selected || hovered ? AppColors.neutral4 : Colors.transparent,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Row(
        children: [
          Expanded(child: child),
          if (selected) ...[
            const SizedBox(width: AppSpacing.xs),
            const PhosphorIcon(
              PhosphorIconsBold.check,
              size: 14,
              color: AppColors.primary9,
            ),
          ],
        ],
      ),
    );
  }
}
