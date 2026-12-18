import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Contextual batch action bar displayed when one or more weblinks are selected.
class BulkActionBar extends StatelessWidget {
  const BulkActionBar({
    super.key,
    required this.selectedCount,
    required this.totalCount,
    required this.onSelectAll,
    required this.onClearSelection,
    this.onBulkCategory,
    this.onBulkCollections,
    this.onBulkTags,
    required this.onBulkTrash,
  });

  final int selectedCount;
  final int totalCount;
  final VoidCallback onSelectAll;
  final VoidCallback onClearSelection;
  final ValueChanged<String>? onBulkCategory;
  final VoidCallback? onBulkCollections;
  final VoidCallback? onBulkTags;
  final VoidCallback onBulkTrash;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: const BoxDecoration(
        color: AppColors.neutral1,
        border: Border.symmetric(
          horizontal: BorderSide(color: AppColors.neutral0, width: 2),
        ),
      ),
      child: Row(
        children: [
          Text(
            '$selectedCount selected',
            style: AppTypography.body.copyWith(
              color: AppColors.neutral11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: AppSpacing.xl),
          AppButton.text(
            onPressed: selectedCount < totalCount ? onSelectAll : null,
            child: const Text('Select All'),
          ),
          const SizedBox(width: AppSpacing.xs),
          AppButton.text(
            onPressed: onClearSelection,
            textColor: AppColors.neutral11,
            child: const Text('Clear'),
          ),
          const Spacer(),
          if (onBulkCategory != null) ...[
            AppMenuButton<String>(
              tooltip: 'Set category for selected links',
              onSelected: onBulkCategory!,
              items: AppConstants.categories
                  .map(
                    (c) => AppMenuItem(
                      value: c,
                      label: AppConstants.labelForCategory(c),
                    ),
                  )
                  .toList(),
              triggerBuilder: (toggle) => AppButton.outlinedIcon(
                borderColor: AppColors.neutral3,
                onPressed: toggle,
                icon: const PhosphorIcon(
                  PhosphorIconsDuotone.squaresFour,
                  size: 16,
                ),
                label: const Text('Category'),
              ),
            ),
          ],
          if (onBulkCollections != null) ...[
            const SizedBox(width: AppSpacing.xs),
            AppButton.outlinedIcon(
              borderColor: AppColors.neutral3,
              onPressed: onBulkCollections,
              icon: const PhosphorIcon(PhosphorIconsDuotone.folders, size: 16),
              label: const Text('Add to Collections'),
            ),
          ],
          if (onBulkTags != null) ...[
            const SizedBox(width: AppSpacing.xs),
            AppButton.outlinedIcon(
              borderColor: AppColors.neutral3,
              onPressed: onBulkTags,
              icon: const PhosphorIcon(PhosphorIconsDuotone.tag, size: 16),
              label: const Text('Add Tags'),
            ),
          ],
          const SizedBox(width: AppSpacing.xs),
          AppButton.dangerOutlinedIcon(
            onPressed: onBulkTrash,
            icon: const PhosphorIcon(PhosphorIconsRegular.trash, size: 16),
            label: const Text('Trash'),
          ),
        ],
      ),
    );
  }
}
