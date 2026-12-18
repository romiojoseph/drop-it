import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/repositories/link_repository.dart';
import '../../../data/services/weblink_export_service.dart';
import '../state/home_shortcuts.dart';
import '../state/sidebar_selection.dart';
import '../state/sidebar_selection_label.dart';
import 'home_screen.dart';
import 'home_screen_crud.dart';
import 'home_screen_dialogs.dart';

enum ToolbarMoreAction { exportCsv, exportJson, bulkAdd, collection, tag }

/// Toolbar rendering and search-result labeling for the home screen.
extension HomeScreenToolbar on HomeScreenState {
  Widget buildToolbar() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      color: AppColors.neutral1,
      child: Row(
        children: [
          AppSearchField(
            controller: searchCtrl,
            hint: 'Search ${searchResultCountLabel()} results',
            onChanged: onSearchChanged,
            onCleared: refresh,
          ),
          const Spacer(),
          AppShortcutBadge(
            keys: HomeShortcuts.commandPalette.keys,
            tooltip: HomeShortcuts.commandPalette.tooltip,
            icon: const PhosphorIcon(PhosphorIconsBold.lightning),
            onTap: openCommandPalette,
          ),
          const SizedBox(width: AppSpacing.xxs),
          AppShortcutBadge(
            keys: HomeShortcuts.domainPalette.keys,
            tooltip: HomeShortcuts.domainPalette.tooltip,
            icon: const PhosphorIcon(PhosphorIconsDuotone.globe),
            onTap: openDomainPalette,
          ),
          const SizedBox(width: AppSpacing.xs),
          if (isWeblinksView) ...[
            AppMenuButton<WeblinkSort>(
              tooltip: 'Sort links',
              selectedValue: sort,
              menuWidth: 160,
              onSelected: (value) {
                rebuild(() => sort = value);
                refreshWeblinksOnly();
              },
              items: WeblinkSort.values
                  .map((s) => AppMenuItem(value: s, label: s.label))
                  .toList(),
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                decoration: ShapeDecoration(
                  color: AppColors.neutral3,
                  shape: ContinuousRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.md),
                    side: const BorderSide(color: AppColors.neutral5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const PhosphorIcon(
                      PhosphorIconsRegular.sortAscending,
                      size: 16,
                      color: AppColors.neutral11,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      sort.label,
                      style: AppTypography.label.copyWith(
                        color: AppColors.neutral12,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    const PhosphorIcon(
                      PhosphorIconsRegular.caretDown,
                      size: 16,
                      color: AppColors.neutral10,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          SizedBox(
            height: 32,
            child: AppButton.icon(
              size: AppButtonSize.small,
              onPressed: () => openWeblinkEditor(),
              icon: const PhosphorIcon(PhosphorIconsBold.plus, size: 16),
              label: const Text('Add Link'),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          AppMenuButton<ToolbarMoreAction>(
            tooltip: 'More options',
            alignRight: true,
            menuWidth: 160,
            onSelected: (action) {
              switch (action) {
                case ToolbarMoreAction.exportCsv:
                  exportCurrentList(ExportFormat.csv);
                case ToolbarMoreAction.exportJson:
                  exportCurrentList(ExportFormat.json);
                case ToolbarMoreAction.bulkAdd:
                  openBulkAddDialog();
                case ToolbarMoreAction.collection:
                  openCollectionDialog();
                case ToolbarMoreAction.tag:
                  openTagDialog();
              }
            },
            items: [
              const AppMenuItem(
                value: ToolbarMoreAction.bulkAdd,
                label: 'Multiple Links',
                icon: PhosphorIconsDuotone.listChecks,
              ),
              const AppMenuItem(
                value: ToolbarMoreAction.collection,
                label: 'Collection',
                icon: PhosphorIconsDuotone.folderPlus,
              ),
              const AppMenuItem(
                value: ToolbarMoreAction.tag,
                label: 'Tag',
                icon: PhosphorIconsDuotone.tagSimple,
              ),
              if (isWeblinksView) ...[
                const AppMenuItem(
                  value: ToolbarMoreAction.exportCsv,
                  label: 'Export CSV',
                  icon: PhosphorIconsDuotone.table,
                ),
                const AppMenuItem(
                  value: ToolbarMoreAction.exportJson,
                  label: 'Export JSON',
                  icon: PhosphorIconsDuotone.bracketsCurly,
                ),
              ],
            ],
            triggerBuilder: (toggle) => AppIconButton(
              size: AppIconButtonSize.small,
              icon: const PhosphorIcon(
                PhosphorIconsBold.dotsThree,
                size: 18,
                color: AppColors.neutral11,
              ),
              onPressed: toggle,
            ),
          ),
          if (selection.mode == NavMode.trash && trashCount > 0) ...[
            const SizedBox(width: AppSpacing.xs),
            AppButton.outlinedIcon(
              size: AppButtonSize.small,
              onPressed: confirmEmptyTrash,
              icon: const PhosphorIcon(PhosphorIconsBold.trash, size: 16),
              label: const Text('Empty Bin'),
            ),
          ],
        ],
      ),
    );
  }

  String searchResultCountLabel() {
    final count = SidebarSelectionLabel.searchResultCount(
      selection: selection,
      webLinksCount: webLinks.length,
      collectionsCount: collections.length,
      tagsCount: tags.length,
      trashCount: trashCount,
    );
    return formatCountLabel(count);
  }
}
