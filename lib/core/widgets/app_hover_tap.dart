import 'package:material_ui/material_ui.dart';

/// Shared hover/press wrapper combining [MouseRegion], [GestureDetector], and
/// an optional [AnimatedContainer] surface.
class AppHoverTap extends StatefulWidget {
  const AppHoverTap({
    super.key,
    this.onTap,
    this.enabled = true,
    this.cursor,
    this.behavior = HitTestBehavior.opaque,
    this.duration = const Duration(milliseconds: 120),
    this.curve = Curves.linear,
    this.width,
    this.height,
    this.padding,
    this.alignment,
    this.decorationBuilder,
    this.builder,
    this.child,
  }) : assert(builder != null || child != null);

  final VoidCallback? onTap;
  final bool enabled;
  final MouseCursor? cursor;
  final HitTestBehavior behavior;
  final Duration duration;
  final Curve curve;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final AlignmentGeometry? alignment;
  final Decoration Function(bool hovered, bool pressed)? decorationBuilder;
  final Widget Function(BuildContext context, bool hovered, bool pressed)?
  builder;
  final Widget? child;

  @override
  State<AppHoverTap> createState() => _AppHoverTapState();
}

class _AppHoverTapState extends State<AppHoverTap> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && widget.onTap != null;
    final content =
        widget.builder?.call(context, _hovered, _pressed) ?? widget.child!;

    final surface = widget.decorationBuilder != null
        ? AnimatedContainer(
            duration: widget.duration,
            curve: widget.curve,
            width: widget.width,
            height: widget.height,
            padding: widget.padding,
            alignment: widget.alignment,
            decoration: widget.decorationBuilder!(_hovered, _pressed),
            child: content,
          )
        : content;

    return MouseRegion(
      cursor:
          widget.cursor ??
          (active ? SystemMouseCursors.click : SystemMouseCursors.basic),
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: widget.behavior,
        onTapDown: active ? (_) => setState(() => _pressed = true) : null,
        onTapUp: active ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: active ? () => setState(() => _pressed = false) : null,
        onTap: active ? widget.onTap : null,
        child: surface,
      ),
    );
  }
}
