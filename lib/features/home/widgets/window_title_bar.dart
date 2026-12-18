// ignore_for_file: deprecated_member_use

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:window_manager/legacy.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_hover_tap.dart';

/// Custom frameless title bar with macOS-style window controls on the right.
class WindowTitleBar extends StatefulWidget {
  const WindowTitleBar({super.key, this.title = AppConstants.appTitle});

  final String title;

  @override
  State<WindowTitleBar> createState() => _WindowTitleBarState();
}

class _WindowTitleBarState extends State<WindowTitleBar> with WindowListener {
  bool _isMaximized = false;

  @override
  void initState() {
    super.initState();
    if (Platform.isWindows) {
      windowManager.addListener(this);
      _syncMaximized();
    }
  }

  @override
  void dispose() {
    if (Platform.isWindows) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  Future<void> _syncMaximized() async {
    final maximized = await windowManager.isMaximized();
    if (mounted) {
      setState(() => _isMaximized = maximized);
    }
  }

  @override
  void onWindowMaximize() {
    if (mounted) setState(() => _isMaximized = true);
  }

  @override
  void onWindowUnmaximize() {
    if (mounted) setState(() => _isMaximized = false);
  }

  Future<void> _toggleMaximize() async {
    if (_isMaximized) {
      await windowManager.unmaximize();
    } else {
      await windowManager.maximize();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      color: AppColors.neutral0,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: DragToMoveArea(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onDoubleTap: _toggleMaximize,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.neutral11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          _TrafficLightButton(
            color: AppColors.windowMinimize,
            tooltip: 'Minimize',
            onTap: () => windowManager.minimize(),
          ),
          const SizedBox(width: AppSpacing.xs),
          _TrafficLightButton(
            color: AppColors.windowMaximize,
            tooltip: _isMaximized ? 'Restore' : 'Maximize',
            onTap: _toggleMaximize,
          ),
          const SizedBox(width: AppSpacing.xs),
          _TrafficLightButton(
            color: AppColors.windowClose,
            tooltip: 'Close',
            onTap: () => windowManager.close(),
          ),
        ],
      ),
    );
  }
}

class _TrafficLightButton extends StatelessWidget {
  const _TrafficLightButton({
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: AppHoverTap(
        width: 13,
        height: 13,
        onTap: onTap,
        decorationBuilder: (hovered, _) => BoxDecoration(
          shape: BoxShape.circle,
          color: hovered ? color : color.withValues(alpha: 0.85),
          border: Border.all(
            color: Colors.black.withValues(alpha: 0.2),
            width: 0.5,
          ),
        ),
        child: const SizedBox.shrink(),
      ),
    );
  }
}
