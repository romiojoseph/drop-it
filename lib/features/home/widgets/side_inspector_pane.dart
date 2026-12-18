import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/widgets/widgets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Shared right-hand 540px inspector pane shell with a styled header,
/// scrollable content body, and footer action bar.
class SideInspectorPane extends StatelessWidget {
  const SideInspectorPane({
    super.key,
    required this.title,
    required this.body,
    required this.footer,
    this.headerActions = const [],
    this.onClose,
    this.closeTooltip = 'Close (Esc)',
  });

  final String title;
  final List<Widget> headerActions;
  final VoidCallback? onClose;
  final String closeTooltip;
  final Widget body;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.neutral2,
      child: Container(
        width: 540,
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: AppColors.neutral4, width: 3)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.neutral3, width: 3),
                ),
              ),
              child: Row(
                spacing: AppSpacing.xs,
                children: [
                  Text(
                    title,
                    style: AppTypography.subtitle.copyWith(
                      color: AppColors.neutral12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  ...headerActions,
                  AppIconButton(
                    icon: const PhosphorIcon(PhosphorIconsBold.x, size: 20),
                    tooltip: closeTooltip,
                    onPressed: onClose,
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: AppSpacing.paddingMd,
                child: body,
              ),
            ),
            Container(
              padding: AppSpacing.paddingMd,
              decoration: const BoxDecoration(
                color: AppColors.neutral2,
                border: Border(
                  top: BorderSide(color: AppColors.neutral3, width: 3),
                ),
              ),
              child: footer,
            ),
          ],
        ),
      ),
    );
  }
}
