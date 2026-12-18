import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/widgets/widgets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Grid card used by the collection, tag, and trash management views.
class ManageGridCard extends StatefulWidget {
  const ManageGridCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.count,
    this.subtitle,
    this.deletedAtLabel,
    required this.onTap,
    this.onEdit,
    this.editTooltip = '',
    this.onDelete,
    this.deleteTooltip = '',
    this.onRestore,
    this.isSelected = false,
    this.onToggleSelect,
  });

  final Object icon;
  final Color iconColor;
  final String title;
  final int count;
  final String? subtitle;
  final String? deletedAtLabel;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final String editTooltip;
  final VoidCallback? onDelete;
  final String deleteTooltip;
  final VoidCallback? onRestore;
  final bool isSelected;
  final VoidCallback? onToggleSelect;

  @override
  State<ManageGridCard> createState() => _ManageGridCardState();
}

class _ManageGridCardState extends State<ManageGridCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: ShapeDecoration(
            color: _hovered ? AppColors.neutral3 : AppColors.neutral2,
            shape: ContinuousRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: widget.isSelected
                    ? AppColors.neutral10
                    : (_hovered ? AppColors.neutral6 : AppColors.neutral4),
                width: widget.isSelected ? 1.5 : 1,
              ),
            ),
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PhosphorIcon(widget.icon, size: 40, color: widget.iconColor),
                  const Spacer(),
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.copyWith(
                      color: AppColors.neutral12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.subtitle != null && widget.subtitle!.isNotEmpty
                        ? '${widget.count} items · ${widget.subtitle}'
                        : '${widget.count} items',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.neutral9,
                    ),
                  ),
                  if (widget.deletedAtLabel != null &&
                      widget.deletedAtLabel!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Deleted ${widget.deletedAtLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.label.copyWith(
                        color: AppColors.error.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
              if (_hovered)
                Positioned.fill(
                  child: Container(
                    decoration: ShapeDecoration(
                      color: AppColors.neutral2,
                      shape: ContinuousRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: widget.onRestore != null
                            ? [
                                AppIconButton(
                                  size: AppIconButtonSize.large,
                                  icon: const PhosphorIcon(
                                    PhosphorIconsRegular.arrowCounterClockwise,
                                    size: 24,
                                  ),
                                  tooltip: 'Restore',
                                  onPressed: widget.onRestore,
                                ),
                              ]
                            : [
                                if (widget.onToggleSelect != null) ...[
                                  AppIconButton(
                                    size: AppIconButtonSize.large,
                                    icon: PhosphorIcon(
                                      widget.isSelected
                                          ? PhosphorIconsFill.checkSquare
                                          : PhosphorIconsRegular.square,
                                      size: 24,
                                      color: widget.isSelected
                                          ? AppColors.primary9
                                          : null,
                                    ),
                                    tooltip: widget.isSelected
                                        ? 'Deselect'
                                        : 'Select',
                                    onPressed: widget.onToggleSelect,
                                  ),
                                  const SizedBox(width: AppSpacing.lg),
                                ],
                                AppIconButton(
                                  size: AppIconButtonSize.large,
                                  icon: const PhosphorIcon(
                                    PhosphorIconsFill.pencil,
                                    size: 24,
                                  ),
                                  tooltip: widget.editTooltip,
                                  onPressed: widget.onEdit,
                                ),
                                const SizedBox(width: AppSpacing.lg),
                                AppIconButton(
                                  size: AppIconButtonSize.large,
                                  icon: const PhosphorIcon(
                                    PhosphorIconsDuotone.trash,
                                    size: 24,
                                  ),
                                  tooltip: widget.deleteTooltip,
                                  onPressed: widget.onDelete,
                                ),
                              ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
