import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_button.dart';
import 'app_icon_button.dart';

enum AppNoticeVariant { normal, info, success, warning, danger }

/// Overlay-based bottom-left toast notification system.
class AppNotice {
  AppNotice._();

  static const int _maxVisible = 3;
  static final List<_ToastEntry> _entries = [];
  static OverlayEntry? _overlayEntry;

  static void show(
    BuildContext context,
    String message, {
    String? title,
    AppNoticeVariant variant = AppNoticeVariant.normal,
    Duration duration = const Duration(seconds: 5),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (!context.mounted) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    final entry = _ToastEntry(
      id: Object(),
      title: title ?? _defaultTitleFor(variant),
      message: message,
      variant: variant,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    );

    if (_entries.length >= _maxVisible) {
      _entries.removeAt(0);
    }
    _entries.add(entry);

    void mountOrRaiseOverlay() {
      if (!overlay.mounted) return;
      // Keep already-visible toasts (and their timers/animations) alive; only
      // ask the existing overlay entry to rebuild with the new entry list.
      final existing = _overlayEntry;
      if (existing != null) {
        if (existing.mounted) {
          existing.markNeedsBuild();
        } else {
          _overlayEntry = null;
        }
        if (_overlayEntry != null) return;
      }
      _overlayEntry = OverlayEntry(builder: (_) => const _ToastStackOverlay());
      overlay.insert(_overlayEntry!);
    }

    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_entries.isNotEmpty) {
          mountOrRaiseOverlay();
        }
      });
    } else {
      mountOrRaiseOverlay();
    }
  }

  static void _dismiss(Object id) {
    _entries.removeWhere((e) => e.id == id);
    if (_entries.isEmpty) {
      _overlayEntry?.remove();
      _overlayEntry = null;
    } else {
      _overlayEntry?.markNeedsBuild();
    }
  }

  static String _defaultTitleFor(AppNoticeVariant variant) => switch (variant) {
    AppNoticeVariant.normal => 'Notice',
    AppNoticeVariant.info => 'Info',
    AppNoticeVariant.success => 'Success',
    AppNoticeVariant.warning => 'Warning',
    AppNoticeVariant.danger => 'Alert',
  };
}

class _ToastEntry {
  _ToastEntry({
    required this.id,
    required this.title,
    required this.message,
    required this.variant,
    required this.duration,
    this.actionLabel,
    this.onAction,
  });

  final Object id;
  final String title;
  final String message;
  final AppNoticeVariant variant;
  final Duration duration;
  final String? actionLabel;
  final VoidCallback? onAction;
  bool hasAnimatedIn = false;
  late Duration remaining = duration;
  DateTime? _timerStartedAt;
}

class _ToastStackOverlay extends StatelessWidget {
  const _ToastStackOverlay();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: AppSpacing.lg,
      bottom: AppSpacing.lg,
      child: SafeArea(
        child: Material(
          color: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final entry in AppNotice._entries) ...[
                if (entry != AppNotice._entries.first)
                  const SizedBox(height: AppSpacing.xs),
                _ToastCard(
                  key: ValueKey(entry.id),
                  entry: entry,
                  onDismiss: () => AppNotice._dismiss(entry.id),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ToastCard extends StatefulWidget {
  const _ToastCard({super.key, required this.entry, required this.onDismiss});

  final _ToastEntry entry;
  final VoidCallback onDismiss;

  @override
  State<_ToastCard> createState() => _ToastCardState();
}

class _ToastCardState extends State<_ToastCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animCtrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  Timer? _timer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      reverseDuration: const Duration(milliseconds: 140),
      value: widget.entry.hasAnimatedIn ? 1.0 : 0.0,
    );
    _fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic);
    _slide = Tween<Offset>(
      begin: const Offset(-0.08, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));

    if (!widget.entry.hasAnimatedIn) {
      widget.entry.hasAnimatedIn = true;
      _animCtrl.forward();
    }
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    widget.entry._timerStartedAt = DateTime.now();
    _timer = Timer(widget.entry.remaining, _dismissAnimated);
  }

  void _pauseTimer() {
    _timer?.cancel();
    final startedAt = widget.entry._timerStartedAt;
    if (startedAt != null) {
      final elapsed = DateTime.now().difference(startedAt);
      final left = widget.entry.remaining - elapsed;
      widget.entry.remaining = left.isNegative ? Duration.zero : left;
      widget.entry._timerStartedAt = null;
    }
  }

  Future<void> _dismissAnimated() async {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    _timer?.cancel();
    await _animCtrl.reverse();
    if (mounted) widget.onDismiss();
  }

  @override
  void dispose() {
    if (!_dismissing && widget.entry._timerStartedAt != null) {
      _pauseTimer();
    } else {
      _timer?.cancel();
    }
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final (accent, icon) = switch (e.variant) {
      AppNoticeVariant.normal => (
        AppColors.neutral11,
        PhosphorIconsDuotone.bell,
      ),
      AppNoticeVariant.info => (AppColors.info, PhosphorIconsDuotone.info),
      AppNoticeVariant.success => (
        AppColors.success,
        PhosphorIconsFill.checkCircle,
      ),
      AppNoticeVariant.warning => (
        AppColors.warning,
        PhosphorIconsDuotone.warning,
      ),
      AppNoticeVariant.danger => (
        AppColors.error,
        PhosphorIconsDuotone.warningCircle,
      ),
    };

    final borderColor = e.variant == AppNoticeVariant.normal
        ? AppColors.neutral5
        : accent.withValues(alpha: 0.35);
    final iconBg = e.variant == AppNoticeVariant.normal
        ? AppColors.neutral4
        : accent.withValues(alpha: 0.14);

    return MouseRegion(
      onEnter: (_) => _pauseTimer(),
      onExit: (_) => _startTimer(),
      child: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 300, maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
              decoration: ShapeDecoration(
                color: AppColors.neutral2,
                shape: ContinuousRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.xl),
                  side: BorderSide(color: borderColor, width: 1.5),
                ),
                shadows: [
                  BoxShadow(
                    color: AppColors.neutral0.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: ShapeDecoration(
                      color: iconBg,
                      shape: ContinuousRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSpacing.sm),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: PhosphorIcon(icon, size: 18, color: accent),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.title,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.neutral12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxxs),
                        Text(
                          e.message,
                          style: AppTypography.label.copyWith(
                            color: AppColors.neutral11,
                          ),
                        ),
                        if (e.actionLabel != null && e.onAction != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          AppButton.text(
                            size: AppButtonSize.small,
                            textColor: accent,
                            onPressed: () {
                              e.onAction!();
                              _dismissAnimated();
                            },
                            child: Text(e.actionLabel!),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  AppIconButton(
                    icon: const PhosphorIcon(
                      PhosphorIconsBold.x,
                      size: 14,
                      color: AppColors.neutral9,
                    ),
                    tooltip: 'Dismiss',
                    visualDensity: VisualDensity.compact,
                    onPressed: _dismissAnimated,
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
