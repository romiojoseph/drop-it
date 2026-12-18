import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/db_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/collection_model.dart';
import '../../../data/models/tag_model.dart';
import '../../../data/models/trash_item.dart';
import '../../../data/repositories/link_repository.dart';
import '../state/notice_messages.dart';
import '../state/sidebar_selection.dart';
import '../state/sidebar_selection_label.dart';
import '../state/taxonomy_selection.dart';
import '../state/weblink_actions.dart';
import '../widgets/empty_state.dart';
import '../widgets/manage_grid_card.dart';
import '../widgets/weblink_card.dart';
import 'home_screen.dart';
import 'home_screen_crud.dart';
import 'home_screen_dialogs.dart';
import 'home_screen_url_actions.dart';
import 'manage_grid_view.dart';

/// View builders for the home screen: link list, taxonomy grids, and trash.
extension HomeScreenBody on HomeScreenState {
  String headerTitle() => SidebarSelectionLabel.headerTitle(
    selection: selection,
    webLinksCount: webLinks.length,
    collections: collections,
    tags: tags,
    domainGroups: domainGroups,
    trashCount: trashCount,
  );

  Widget buildBody() {
    switch (selection.mode) {
      case NavMode.allLinks:
      case NavMode.starred:
      case NavMode.readingQueue:
      case NavMode.category:
      case NavMode.domain:
      case NavMode.domainGroup:
      case NavMode.collectionDetail:
      case NavMode.tagDetail:
        return buildWeblinksList();
      case NavMode.collectionsOverview:
        return buildCollectionsGrid();
      case NavMode.tagsOverview:
        return buildTagsManager();
      case NavMode.trash:
        return buildTrashList();
    }
  }

  Widget buildWeblinksList() {
    if (webLinks.isEmpty) {
      return EmptyState(
        icon: PhosphorIconsDuotone.bookmark,
        title: 'No links found',
        subtitle: searchCtrl.text.trim().isNotEmpty
            ? 'Try a different search query.'
            : 'Press Ctrl+V with a copied URL or click "Add Link".',
        actionLabel: 'Add Link',
        onAction: () => openWeblinkEditor(),
      );
    }

    final collectionsById = {for (final c in collections) c.id: c};

    return ListView.separated(
      padding: const EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.xxs,
        bottom: 0,
      ),
      itemCount: webLinks.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, index) {
        final link = webLinks[index];
        final isSelected = selectedIds.contains(link.id);
        final isActive = inspectedWeblink?.id == link.id;

        return WeblinkCard(
          key: ValueKey(link.id),
          weblink: link,
          collectionsById: collectionsById,
          isActive: isActive,
          isSelected: isSelected,
          onTap: () => rebuild(() => inspectedWeblink = link),
          onToggleSelect: () => rebuild(
            () => TaxonomySelection.toggleSetItem(
              selectedIds,
              link.id,
              !isSelected,
            ),
          ),
          onToggleStar: () async {
            final notice = await WeblinkActions.toggleStar(repository, link);
            showNoticePayload(notice);
            await refresh();
          },
          onToggleQueue: () async {
            final notice = await WeblinkActions.toggleQueue(repository, link);
            showNoticePayload(notice);
            await refresh();
          },
          onOpenUrl: () => handleOpenUrl(link.url),
          onCopyUrl: () => handleCopyUrl(link.url),
          onTrash: () async {
            final notice = await WeblinkActions.trashWeblink(repository, link);
            if (inspectedWeblink?.id == link.id) {
              inspectedWeblink = null;
            }
            showNoticePayload(notice);
            await refresh();
          },
        );
      },
    );
  }

  Widget buildCollectionsGrid() {
    if (collections.isEmpty) {
      return EmptyState(
        icon: PhosphorIconsDuotone.folderOpen,
        title: 'No collections yet',
        subtitle: 'Group weblinks into collections.',
        actionLabel: 'New Collection',
        onAction: () => openCollectionDialog(),
      );
    }

    final q = searchCtrl.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? collections
        : collections.where((c) => c.title.toLowerCase().contains(q)).toList();

    return ManageGridView<CollectionModel>(
      items: filtered,
      emptyState: const EmptyState(
        icon: PhosphorIconsDuotone.folderOpen,
        title: 'No matching collections',
        subtitle: 'Try a different search query.',
      ),
      itemBuilder: (_, c) {
        final isSelected = selectedIds.contains(c.id);
        return ManageGridCard(
          key: ValueKey('collection-${c.id}'),
          icon: PhosphorIconsDuotone.folderSimple,
          iconColor: AppColors.primary9,
          title: c.title,
          count: c.itemCount,
          isSelected: isSelected,
          onToggleSelect: () => rebuild(
            () =>
                TaxonomySelection.toggleSetItem(selectedIds, c.id, !isSelected),
          ),
          onTap: () {
            rebuild(() {
              selection = SidebarSelection(
                mode: NavMode.collectionDetail,
                collectionId: c.id,
              );
            });
            refresh();
          },
          onEdit: () => openCollectionDialog(c),
          editTooltip: 'Edit collection',
          onDelete: () async {
            await repository?.trashCollection(c.id);
            showNoticePayload(
              NoticeMessages.movedToTrash(
                'Moved collection "${c.title}" to Trash.',
                title: 'Collection Moved to Trash',
              ),
            );
            await refresh();
          },
          deleteTooltip: 'Move to Trash',
        );
      },
    );
  }

  Widget buildTagsManager() {
    if (tags.isEmpty) {
      return EmptyState(
        icon: PhosphorIconsDuotone.tag,
        title: 'No tags yet',
        subtitle:
            'Add tags to organize links across categories and collections.',
        actionLabel: 'New Tag',
        onAction: () => openTagDialog(),
      );
    }

    final q = searchCtrl.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? tags
        : tags.where((t) => t.name.toLowerCase().contains(q)).toList();

    return ManageGridView<TagModel>(
      items: filtered,
      emptyState: const EmptyState(
        icon: PhosphorIconsDuotone.tag,
        title: 'No matching tags',
        subtitle: 'Try a different search query.',
      ),
      itemBuilder: (_, t) {
        final isSelected = selectedIds.contains(t.id);
        return ManageGridCard(
          key: ValueKey('tag-${t.id}'),
          icon: PhosphorIconsDuotone.tag,
          iconColor: AppColors.info,
          title: '#${t.name}',
          count: t.itemCount,
          isSelected: isSelected,
          onToggleSelect: () => rebuild(
            () =>
                TaxonomySelection.toggleSetItem(selectedIds, t.id, !isSelected),
          ),
          onTap: () {
            rebuild(() {
              selection = SidebarSelection(
                mode: NavMode.tagDetail,
                tagId: t.id,
              );
            });
            refresh();
          },
          onEdit: () => openTagDialog(t),
          editTooltip: 'Edit tag',
          onDelete: () async {
            await repository?.trashTag(t.id);
            showNoticePayload(
              NoticeMessages.movedToTrash(
                'Moved tag "${t.name}" to Trash.',
                title: 'Tag Moved to Trash',
              ),
            );
            await refresh();
          },
          deleteTooltip: 'Move to Trash',
        );
      },
    );
  }

  Widget buildTrashList() {
    if (trash.isEmpty) {
      return const EmptyState(
        icon: PhosphorIconsRegular.trash,
        title: 'Trash is empty',
        subtitle: 'Deleted links, collections, and tags appear here until you empty the bin.',
      );
    }

    final q = searchCtrl.text.trim().toLowerCase();
    final filteredTrash = q.isEmpty
        ? trash
        : trash
              .where(
                (item) =>
                    item.title.toLowerCase().contains(q) ||
                    (item.subtitle?.toLowerCase().contains(q) ?? false) ||
                    (item.weblink?.url.toLowerCase().contains(q) ?? false),
              )
              .toList();

    final collectionsById = {for (final c in collections) c.id: c};
    final trashedLinks = filteredTrash
        .where((item) => item.entityType == DbConstants.entityWeblink)
        .toList();
    final trashedCollections = filteredTrash
        .where((item) => item.entityType == DbConstants.entityCollection)
        .toList();
    final trashedTags = filteredTrash
        .where((item) => item.entityType == DbConstants.entityTag)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.lg,
            top: AppSpacing.xs,
            right: AppSpacing.lg,
            bottom: AppSpacing.sm,
          ),
          child: Row(
            children: [
              AppChoiceChip(
                size: AppChipSize.large,
                label: Text('Links (${trashedLinks.length})'),
                selected: trashTabIndex == 0,
                onSelected: (_) => rebuild(() => trashTabIndex = 0),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppChoiceChip(
                size: AppChipSize.large,
                label: Text('Collections (${trashedCollections.length})'),
                selected: trashTabIndex == 1,
                onSelected: (_) => rebuild(() => trashTabIndex = 1),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppChoiceChip(
                size: AppChipSize.large,
                label: Text('Tags (${trashedTags.length})'),
                selected: trashTabIndex == 2,
                onSelected: (_) => rebuild(() => trashTabIndex = 2),
              ),
            ],
          ),
        ),
        Expanded(
          child: switch (trashTabIndex) {
            0 =>
              trashedLinks.isEmpty
                  ? const EmptyState(
                      icon: PhosphorIconsDuotone.link,
                      title: 'No deleted links',
                      subtitle: 'Trashed links will appear here.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.only(
                        left: AppSpacing.lg,
                        top: AppSpacing.xs,
                        right: AppSpacing.lg,
                        bottom: AppSpacing.lg,
                      ),
                      itemCount: trashedLinks.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (_, index) {
                        final item = trashedLinks[index];
                        final w = item.weblink;
                        if (w == null) return const SizedBox.shrink();
                        return WeblinkCard(
                          key: ValueKey(w.id),
                          weblink: w,
                          collectionsById: collectionsById,
                          isActive: false,
                          isSelected: false,
                          isTrashed: true,
                          deletedAtLabel: DateFormatter.formatLocal12Hr(
                            item.deletedAt,
                          ),
                          onTap: () {},
                          onToggleSelect: () {},
                          onToggleStar: () {},
                          onToggleQueue: () {},
                          onOpenUrl: () => handleOpenUrl(w.url),
                          onCopyUrl: () => handleCopyUrl(w.url),
                          onTrash: () {},
                          onRestore: () async {
                            final notice =
                                await WeblinkActions.restoreFromTrash(
                                  repository,
                                  entityType: item.entityType,
                                  entityId: item.entityId,
                                  title: item.title,
                                  noticeTitle: 'Link Restored',
                                );
                            showNoticePayload(notice);
                            await refresh();
                          },
                        );
                      },
                    ),
            1 => buildTrashGrid(
              items: trashedCollections,
              emptyState: const EmptyState(
                icon: PhosphorIconsDuotone.folderSimple,
                title: 'No deleted collections',
                subtitle: 'Trashed collections will appear here.',
              ),
              icon: PhosphorIconsDuotone.folderSimple,
              iconColor: AppColors.primary9,
              titleBuilder: (item) => item.collection?.title ?? item.title,
              countBuilder: (item) => item.collection?.itemCount ?? 0,
              restoredTitle: 'Collection Restored',
            ),
            _ => buildTrashGrid(
              items: trashedTags,
              emptyState: const EmptyState(
                icon: PhosphorIconsDuotone.tag,
                title: 'No deleted tags',
                subtitle: 'Trashed tags will appear here.',
              ),
              icon: PhosphorIconsDuotone.tag,
              iconColor: AppColors.info,
              titleBuilder: (item) => '#${item.tag?.name ?? item.title}',
              countBuilder: (item) => item.tag?.itemCount ?? 0,
              restoredTitle: 'Tag Restored',
            ),
          },
        ),
      ],
    );
  }

  Widget buildTrashGrid({
    required List<TrashItem> items,
    required EmptyState emptyState,
    required Object icon,
    required Color iconColor,
    required String Function(TrashItem item) titleBuilder,
    required int Function(TrashItem item) countBuilder,
    required String restoredTitle,
  }) {
    return ManageGridView<TrashItem>(
      items: items,
      emptyState: emptyState,
      spacing: AppSpacing.md,
      itemBuilder: (_, item) {
        final deletedAt = DateFormatter.formatLocal12Hr(item.deletedAt);
        return ManageGridCard(
          key: ValueKey('trash-${item.trashId}'),
          icon: icon,
          iconColor: iconColor,
          title: titleBuilder(item),
          count: countBuilder(item),
          deletedAtLabel: deletedAt,
          onTap: () {},
          onRestore: () async {
            final notice = await WeblinkActions.restoreFromTrash(
              repository,
              entityType: item.entityType,
              entityId: item.entityId,
              title: item.title,
              noticeTitle: restoredTitle,
            );
            showNoticePayload(notice);
            await refresh();
          },
        );
      },
    );
  }
}
