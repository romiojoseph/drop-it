import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../state/weblink_form_controller.dart';
import 'weblink_taxonomy_sections.dart';

/// Shared form fields for editing a weblink's URL, metadata, category,
/// collections, tags, and plain-text notes.
class WeblinkFormFields extends StatelessWidget {
  const WeblinkFormFields({
    super.key,
    required this.controller,
    this.autofocusUrl = false,
  });

  final WeblinkFormController controller;
  final bool autofocusUrl;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        // Cached in the controller per URL string; rebuilding for unrelated
        // form changes no longer re-runs the ClearURLs engine.
        final isShortlink = controller.isShortlink;
        final cleanCheck = controller.cleanCheck;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: controller.urlCtrl,
                    autofocus: autofocusUrl,
                    decoration: InputDecoration(
                      hintText: 'Paste a link (e.g. https://example.com)',
                      errorText: controller.urlError,
                    ),
                    onChanged: controller.onUrlChanged,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                AppButton.outlinedIcon(
                  onPressed: controller.fetchingMeta
                      ? null
                      : () => controller.fetchMetadata(overwrite: true),
                  icon: controller.fetchingMeta
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const PhosphorIcon(
                          PhosphorIconsDuotone.magicWand,
                          size: 16,
                        ),
                  label: const Text('Fetch'),
                ),
                if (isShortlink) ...[
                  const SizedBox(width: AppSpacing.xs),
                  AppButton.outlinedIcon(
                    onPressed: controller.resolvingShortlink
                        ? null
                        : controller.resolveShortlink,
                    icon: controller.resolvingShortlink
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const PhosphorIcon(
                            PhosphorIconsDuotone.link,
                            size: 16,
                          ),
                    label: const Text('Resolve'),
                  ),
                ],
              ],
            ),
            if (cleanCheck.hasChanges) ...[
              const SizedBox(height: AppSpacing.xs),
              Align(
                alignment: Alignment.centerLeft,
                child: AppActionChip(
                  avatar: const PhosphorIcon(
                    PhosphorIconsDuotone.broom,
                    size: 14,
                    color: AppColors.primary9,
                  ),
                  label: Text(
                    'Trim ${cleanCheck.removedParams.length} tracker${cleanCheck.removedParams.length == 1 ? '' : 's'}',
                    style: AppTypography.label.copyWith(
                      color: AppColors.primary9,
                    ),
                  ),
                  onPressed: controller.cleanTrackers,
                ),
              ),
            ],
            if (controller.fetchStatus != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                controller.fetchStatus!,
                style: AppTypography.label.copyWith(
                  color: AppColors.neutral11.withValues(alpha: 0.85),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: controller.titleCtrl,
              decoration: const InputDecoration(hintText: 'Title'),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextArea(
              controller: controller.descCtrl,
              maxLines: 8,
              decoration: const InputDecoration(hintText: 'Description'),
            ),
            const SizedBox(height: AppSpacing.lg),
            CategoryChoiceSection(
              selectedCategory: controller.category,
              onCategoryChanged: controller.setCategory,
            ),
            const SizedBox(height: AppSpacing.xxl),
            AppSwitchTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              hoverColor: Colors.transparent,
              controlAffinity: ListTileControlAffinity.trailing,
              title: Text(
                'Add to Reading Queue',
                style: AppTypography.subtitle.copyWith(
                  color: AppColors.neutral12.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w600,
                ),
              ),
              value: controller.inQueue,
              onChanged: controller.setInQueue,
            ),
            const SizedBox(height: AppSpacing.xl),
            CollectionPickerSection(
              filterController: controller.collectionFilterCtrl,
              collections: controller.collections,
              selectedCollectionIds: controller.selectedCollections,
              onToggleCollection: controller.toggleCollection,
              onFilterChanged: controller.notifyFilterChanged,
              onAddCollection: controller.canCreateCollection
                  ? controller.addOrSelectCollection
                  : null,
            ),
            const SizedBox(height: AppSpacing.xl),
            TagPickerSection(
              newTagController: controller.newTagCtrl,
              availableTagNames: controller.availableTagNames,
              selectedTags: controller.selectedTags,
              onAddCustomTag: controller.addCustomTag,
              onToggleTag: controller.toggleTag,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextArea(
              controller: controller.notesCtrl,
              maxLines: 8,
              decoration: const InputDecoration(hintText: 'Write any notes'),
            ),
          ],
        );
      },
    );
  }
}
