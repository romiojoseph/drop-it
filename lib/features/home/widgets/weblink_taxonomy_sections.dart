import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/models/collection_model.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import 'checkbox_grid.dart';

/// Shared category choice chips row.
class CategoryChoiceSection extends StatelessWidget {
  const CategoryChoiceSection({
    super.key,
    required this.selectedCategory,
    required this.onCategoryChanged,
    this.enabled = true,
  });

  final String selectedCategory;
  final ValueChanged<String> onCategoryChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: AppConstants.categories.map((c) {
        return AppChoiceChip(
          size: AppChipSize.large,
          label: Text(AppConstants.labelForCategory(c)),
          selected: selectedCategory == c,
          onSelected: !enabled
              ? null
              : (selected) {
                  if (selected) onCategoryChanged(c);
                },
        );
      }).toList(),
    );
  }
}

/// Shared collection filter and 2-column checkbox grid.
class CollectionPickerSection extends StatelessWidget {
  const CollectionPickerSection({
    super.key,
    required this.filterController,
    required this.collections,
    required this.selectedCollectionIds,
    required this.onToggleCollection,
    this.onFilterChanged,
    this.onAddCollection,
    this.enabled = true,
  });

  final TextEditingController filterController;
  final List<CollectionModel> collections;
  final Set<int> selectedCollectionIds;
  final void Function(int collectionId, bool selected) onToggleCollection;
  final VoidCallback? onFilterChanged;
  final VoidCallback? onAddCollection;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Collections (${selectedCollectionIds.length} selected)',
          style: AppTypography.body.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.neutral11,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (collections.isEmpty && onAddCollection == null)
          Text(
            'No collections created yet.',
            style: AppTypography.caption.copyWith(color: AppColors.neutral9),
          )
        else
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: filterController,
            builder: (context, filterValue, _) {
              final filterQuery = filterValue.text.trim().toLowerCase();
              final filteredCollections = filterQuery.isEmpty
                  ? collections
                  : collections
                        .where(
                          (c) => c.title.toLowerCase().contains(filterQuery),
                        )
                        .toList();
              final filterField = AppTextField(
                controller: filterController,
                size: AppFieldSize.small,
                enabled: enabled,
                decoration: InputDecoration(
                  hintText: onAddCollection != null
                      ? 'Filter or add collection...'
                      : 'Filter collections...',
                  prefixIcon: const PhosphorIcon(
                    PhosphorIconsRegular.magnifyingGlass,
                    size: 16,
                  ),
                ),
                onChanged: (_) => onFilterChanged?.call(),
                onSubmitted: onAddCollection != null
                    ? (_) => onAddCollection!()
                    : null,
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (onAddCollection != null)
                    Row(
                      children: [
                        Expanded(child: filterField),
                        const SizedBox(width: AppSpacing.xs),
                        AppButton.outlined(
                          size: AppButtonSize.small,
                          onPressed: enabled ? onAddCollection : null,
                          child: const Text('Add Collection'),
                        ),
                      ],
                    )
                  else
                    filterField,
                  if (filteredCollections.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    CheckboxGrid(
                      itemCount: filteredCollections.length,
                      itemBuilder: (_, idx) {
                        final c = filteredCollections[idx];
                        final selected = selectedCollectionIds.contains(c.id);
                        return AppCheckboxTile(
                          dense: true,
                          size: AppFieldSize.small,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: selected,
                          title: Text(
                            c.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? AppColors.primary9
                                  : AppColors.neutral11,
                            ),
                          ),
                          onChanged: enabled
                              ? (v) => onToggleCollection(c.id, v == true)
                              : null,
                        );
                      },
                    ),
                  ],
                ],
              );
            },
          ),
      ],
    );
  }
}

/// Shared tag filter/creator input and 2-column checkbox grid.
class TagPickerSection extends StatelessWidget {
  const TagPickerSection({
    super.key,
    required this.newTagController,
    required this.availableTagNames,
    required this.selectedTags,
    required this.onAddCustomTag,
    required this.onToggleTag,
    this.enabled = true,
  });

  final TextEditingController newTagController;
  final List<String> availableTagNames;
  final Set<String> selectedTags;
  final VoidCallback onAddCustomTag;
  final void Function(String tag, bool selected) onToggleTag;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tags (${selectedTags.length} selected)',
          style: AppTypography.body.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.neutral11,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: newTagController,
          builder: (context, tagValue, _) {
            final tagQuery = tagValue.text.trim().toLowerCase();
            final filteredTags = tagQuery.isEmpty
                ? availableTagNames
                : availableTagNames
                      .where((t) => t.toLowerCase().contains(tagQuery))
                      .toList();
            final canAddTag =
                enabled && tagQuery.isNotEmpty && filteredTags.isEmpty;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: newTagController,
                        size: AppFieldSize.small,
                        enabled: enabled,
                        decoration: const InputDecoration(
                          hintText: 'Filter or add tag...',
                          prefixIcon: PhosphorIcon(
                            PhosphorIconsRegular.magnifyingGlass,
                            size: 16,
                          ),
                        ),
                        onSubmitted: (_) {
                          if (canAddTag) onAddCustomTag();
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    AppButton.outlined(
                      size: AppButtonSize.small,
                      onPressed: canAddTag ? onAddCustomTag : null,
                      child: const Text('Add Tag'),
                    ),
                  ],
                ),
                if (filteredTags.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  CheckboxGrid(
                    itemCount: filteredTags.length,
                    itemBuilder: (_, idx) {
                      final tag = filteredTags[idx];
                      final selected = selectedTags.contains(tag);
                      return AppCheckboxTile(
                        dense: true,
                        size: AppFieldSize.small,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: selected,
                        title: Text(
                          tag,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: selected
                                ? AppColors.primary9
                                : AppColors.neutral12,
                          ),
                        ),
                        onChanged: enabled
                            ? (v) => onToggleTag(tag, v ?? false)
                            : null,
                      );
                    },
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
