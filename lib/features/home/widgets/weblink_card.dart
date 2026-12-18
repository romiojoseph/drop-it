import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/models/collection_model.dart';
import '../../../data/models/weblink.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Card displaying a saved weblink with metadata, tags, collections,
/// inspector selection state, and bulk-selection support.
class WeblinkCard extends StatelessWidget {
  const WeblinkCard({
    super.key,
    required this.weblink,
    required this.collectionsById,
    required this.isActive,
    required this.isSelected,
    required this.onTap,
    required this.onToggleSelect,
    required this.onToggleStar,
    required this.onToggleQueue,
    required this.onOpenUrl,
    required this.onCopyUrl,
    required this.onTrash,
    this.isTrashed = false,
    this.deletedAtLabel,
    this.onRestore,
  });

  final Weblink weblink;
  final Map<int, CollectionModel> collectionsById;
  final bool isActive;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onToggleSelect;
  final VoidCallback onToggleStar;
  final VoidCallback onToggleQueue;
  final VoidCallback onOpenUrl;
  final VoidCallback onCopyUrl;
  final VoidCallback onTrash;
  final bool isTrashed;
  final String? deletedAtLabel;
  final VoidCallback? onRestore;

  @override
  Widget build(BuildContext context) {
    final createdStr = DateFormatter.formatLocal12Hr(weblink.createdAt);
    final updatedStr = DateFormatter.formatLocal12Hr(weblink.updatedAt);
    final showUpdated =
        updatedStr.isNotEmpty && weblink.updatedAt != weblink.createdAt;
    final domainText = weblink.domain ?? weblink.url;
    final collectionNames = weblink.collectionIds
        .map((id) => collectionsById[id]?.title)
        .whereType<String>()
        .toList();

    final borderColor = isSelected || isActive
        ? AppColors.neutral0
        : AppColors.neutral3;

    return Material(
      color: isActive ? AppColors.neutral3 : AppColors.neutral2,
      borderRadius: BorderRadius.circular(AppSpacing.sm),
      child: InkWell(
        onTap: onTap,
        onLongPress: onToggleSelect,
        borderRadius: BorderRadius.circular(AppSpacing.sm),
        child: Container(
          padding: AppSpacing.paddingMd,
          decoration: ShapeDecoration(
            shape: ContinuousRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.xl),
              side: BorderSide(color: borderColor, width: 2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          weblink.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.heading6.copyWith(
                            color: AppColors.neutral12.withValues(alpha: 0.85),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          domainText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.primary8,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.xxs,
                    children: isTrashed
                        ? [
                            _ActionButton(
                              icon: PhosphorIconsRegular.arrowSquareOut,
                              tooltip: 'Open in browser (Shift+Click for raw)',
                              onPressed: onOpenUrl,
                            ),
                            _ActionButton(
                              icon: PhosphorIconsRegular.copy,
                              tooltip: 'Copy URL (Shift+Click for raw)',
                              onPressed: onCopyUrl,
                            ),
                            const SizedBox(width: AppSpacing.xxs),
                            AppButton.outlinedIcon(
                              size: AppButtonSize.small,
                              borderColor: AppColors.neutral4,
                              icon: const PhosphorIcon(
                                PhosphorIconsRegular.arrowCounterClockwise,
                                size: 15,
                              ),
                              label: const Text('Restore'),
                              onPressed: onRestore,
                            ),
                          ]
                        : [
                            AppIconButton(
                              icon: PhosphorIcon(
                                weblink.isStarred
                                    ? PhosphorIconsFill.star
                                    : PhosphorIconsRegular.star,
                                size: 20,
                                color: weblink.isStarred
                                    ? AppColors.primary9
                                    : AppColors.neutral10,
                              ),
                              tooltip: weblink.isStarred ? 'Unstar' : 'Star',
                              visualDensity: VisualDensity.compact,
                              onPressed: onToggleStar,
                            ),
                            AppIconButton(
                              icon: PhosphorIcon(
                                weblink.inQueue
                                    ? PhosphorIconsDuotone.checkSquareOffset
                                    : PhosphorIconsDuotone.listPlus,
                                size: 20,
                                color: weblink.inQueue
                                    ? AppColors.success
                                    : AppColors.neutral10,
                              ),
                              tooltip: weblink.inQueue
                                  ? 'Mark as Read (remove from queue)'
                                  : 'Add to Reading Queue',
                              visualDensity: VisualDensity.compact,
                              onPressed: onToggleQueue,
                            ),
                            _ActionButton(
                              icon: isSelected
                                  ? PhosphorIconsFill.checkSquare
                                  : PhosphorIconsRegular.square,
                              color: isSelected
                                  ? AppColors.primary9
                                  : AppColors.neutral10,
                              tooltip: isSelected ? 'Deselect' : 'Select',
                              onPressed: onToggleSelect,
                            ),
                            _ActionButton(
                              icon: PhosphorIconsRegular.arrowSquareOut,
                              tooltip: 'Open in browser (Shift+Click for raw)',
                              onPressed: onOpenUrl,
                            ),
                            _ActionButton(
                              icon: PhosphorIconsRegular.copy,
                              tooltip: 'Copy URL (Shift+Click for raw)',
                              onPressed: onCopyUrl,
                            ),
                            _ActionButton(
                              icon: PhosphorIconsRegular.trash,
                              tooltip: 'Move to Trash',
                              onPressed: onTrash,
                            ),
                          ],
                  ),
                ],
              ),
              if (weblink.description != null &&
                  weblink.description!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  weblink.description!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    color: AppColors.neutral11.withValues(alpha: 0.85),
                  ),
                ),
              ],
              if (weblink.notes != null && weblink.notes!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Container(
                  width: double.infinity,
                  padding: AppSpacing.paddingSm,
                  decoration: BoxDecoration(
                    color: AppColors.neutral1,
                    border: const Border(
                      left: BorderSide(color: AppColors.neutral7, width: 3),
                    ),
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(AppSpacing.xs),
                      bottomRight: Radius.circular(AppSpacing.xs),
                    ),
                  ),
                  child: Text(
                    weblink.notes!,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.neutral11,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xxs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AppBadge(
                    label: AppConstants.labelForCategory(weblink.category),
                  ),
                  ...collectionNames.map(
                    (name) => AppBadge(
                      label: name,
                      icon: PhosphorIconsDuotone.folderSimple,
                      iconSize: 16,
                      iconGap: AppSpacing.xxs,
                      variant: AppBadgeVariant.primary,
                    ),
                  ),
                  ...weblink.tags.map(
                    (tag) => AppBadge(
                      label: tag,
                      icon: PhosphorIconsDuotone.hash,
                      iconSize: 16,
                      iconGap: AppSpacing.xxs,
                      variant: AppBadgeVariant.info,
                    ),
                  ),
                  if (createdStr.isNotEmpty)
                    Text(
                      createdStr,
                      style: AppTypography.label.copyWith(
                        color: AppColors.neutral11.withValues(alpha: 0.64),
                      ),
                    ),
                  if (showUpdated)
                    Text(
                      'Updated $updatedStr',
                      style: AppTypography.label.copyWith(
                        color: AppColors.neutral11.withValues(alpha: 0.64),
                      ),
                    ),
                  if (deletedAtLabel != null && deletedAtLabel!.isNotEmpty)
                    Text(
                      'Deleted $deletedAtLabel',
                      style: AppTypography.label.copyWith(
                        color: AppColors.error.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color = AppColors.neutral10,
  });

  final Object icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppIconButton(
      icon: PhosphorIcon(icon, size: 20, color: color),
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      onPressed: onPressed,
    );
  }
}
