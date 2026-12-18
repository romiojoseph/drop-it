import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/collection_model.dart';
import '../../../data/models/tag_model.dart';
import '../state/sidebar_selection.dart';
import 'sidebar_section.dart';

export '../state/sidebar_selection.dart';

/// Left navigation rail displaying categories, collections, tags, and trash.
class SidebarNav extends StatefulWidget {
  const SidebarNav({
    super.key,
    required this.selection,
    required this.totalLinksCount,
    required this.starredCount,
    required this.queueCount,
    required this.categoryCounts,
    required this.collections,
    required this.tags,
    required this.trashCount,
    required this.onSelect,
    required this.onAddCollection,
    required this.onAddTag,
    required this.onOpenDatabaseInfo,
  });

  final SidebarSelection selection;
  final int totalLinksCount;
  final int starredCount;
  final int queueCount;
  final Map<String, int> categoryCounts;
  final List<CollectionModel> collections;
  final List<TagModel> tags;
  final int trashCount;
  final ValueChanged<SidebarSelection> onSelect;
  final VoidCallback onAddCollection;
  final VoidCallback onAddTag;
  final VoidCallback onOpenDatabaseInfo;

  @override
  State<SidebarNav> createState() => _SidebarNavState();
}

class _SidebarNavState extends State<SidebarNav> {
  bool _categoriesExpanded = true;
  bool _collectionsExpanded = true;
  bool _tagsExpanded = true;

  static const Map<String, Object> _categoryIcons = {
    'unsorted': PhosphorIconsDuotone.tray,
    'notes': PhosphorIconsDuotone.note,
    'highlights': PhosphorIconsDuotone.highlighter,
    'links': PhosphorIconsDuotone.link,
    'articles': PhosphorIconsDuotone.article,
    'images': PhosphorIconsDuotone.image,
    'videos': PhosphorIconsDuotone.videoCamera,
    'documents': PhosphorIconsDuotone.fileText,
    'audios': PhosphorIconsDuotone.musicNotes,
  };

  void _onCollectionTap(int id) {
    if (!HardwareKeyboard.instance.isControlPressed) {
      widget.onSelect(
        SidebarSelection(mode: NavMode.collectionDetail, collectionId: id),
      );
      return;
    }
    widget.onSelect(widget.selection.toggleFilterCollection(id));
  }

  void _onTagTap(int id) {
    if (!HardwareKeyboard.instance.isControlPressed) {
      widget.onSelect(SidebarSelection(mode: NavMode.tagDetail, tagId: id));
      return;
    }
    widget.onSelect(widget.selection.toggleFilterTag(id));
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.neutral2,
      child: Container(
        width: 248,
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: AppColors.neutral4)),
        ),
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.only(
                      left: AppSpacing.xs,
                      top: AppSpacing.xs,
                      right: AppSpacing.xs,
                      bottom: AppSpacing.xxxs,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        children: [
                          _NavTile(
                            icon: PhosphorIconsDuotone.infinity,
                            label: 'All Links',
                            count: widget.totalLinksCount,
                            selected: widget.selection.mode == NavMode.allLinks,
                            onTap: () => widget.onSelect(
                              const SidebarSelection(mode: NavMode.allLinks),
                            ),
                          ),
                          _NavTile(
                            icon: PhosphorIconsRegular.star,
                            label: 'Starred',
                            count: widget.starredCount,
                            selected: widget.selection.mode == NavMode.starred,
                            onTap: () => widget.onSelect(
                              const SidebarSelection(mode: NavMode.starred),
                            ),
                          ),
                          _NavTile(
                            icon: PhosphorIconsDuotone.playlist,
                            label: 'Reading Queue',
                            count: widget.queueCount,
                            selected:
                                widget.selection.mode == NavMode.readingQueue,
                            onTap: () => widget.onSelect(
                              const SidebarSelection(
                                mode: NavMode.readingQueue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  StickySidebarSection(
                    title: 'Categories',
                    expanded: _categoriesExpanded,
                    onToggleExpand: () => setState(
                      () => _categoriesExpanded = !_categoriesExpanded,
                    ),
                    itemCount: AppConstants.categories.length,
                    itemBuilder: (_, idx) {
                      final cat = AppConstants.categories[idx];
                      return _NavTile(
                        icon:
                            _categoryIcons[cat] ?? PhosphorIconsDuotone.folder,
                        label: AppConstants.labelForCategory(cat),
                        count: widget.categoryCounts[cat] ?? 0,
                        selected:
                            widget.selection.mode == NavMode.category &&
                            widget.selection.category == cat,
                        onTap: () => widget.onSelect(
                          SidebarSelection(
                            mode: NavMode.category,
                            category: cat,
                          ),
                        ),
                      );
                    },
                  ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.sm),
                  ),
                  StickySidebarSection(
                    title: 'Collections',
                    expanded: _collectionsExpanded,
                    onToggleExpand: () => setState(
                      () => _collectionsExpanded = !_collectionsExpanded,
                    ),
                    onAdd: widget.onAddCollection,
                    onViewAll: () => widget.onSelect(
                      const SidebarSelection(
                        mode: NavMode.collectionsOverview,
                      ),
                    ),
                    itemCount: widget.collections.length,
                    itemBuilder: (_, idx) {
                      final c = widget.collections[idx];
                      return _NavTile(
                        icon: PhosphorIconsDuotone.folder,
                        label: c.title,
                        count: c.itemCount,
                        selected:
                            (widget.selection.mode ==
                                    NavMode.collectionDetail &&
                                widget.selection.collectionId == c.id) ||
                            widget.selection.filterCollectionIds.contains(c.id),
                        onTap: () => _onCollectionTap(c.id),
                      );
                    },
                  ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.xs),
                  ),
                  StickySidebarSection(
                    title: 'Tags',
                    expanded: _tagsExpanded,
                    onToggleExpand: () =>
                        setState(() => _tagsExpanded = !_tagsExpanded),
                    onAdd: widget.onAddTag,
                    onViewAll: () => widget.onSelect(
                      const SidebarSelection(mode: NavMode.tagsOverview),
                    ),
                    padding: const EdgeInsets.only(
                      left: AppSpacing.xs,
                      right: AppSpacing.xs,
                      bottom: AppSpacing.xs,
                    ),
                    itemCount: widget.tags.length,
                    itemBuilder: (_, idx) {
                      final t = widget.tags[idx];
                      return _NavTile(
                        icon: PhosphorIconsDuotone.tag,
                        label: t.name,
                        count: t.itemCount,
                        selected:
                            (widget.selection.mode == NavMode.tagDetail &&
                                widget.selection.tagId == t.id) ||
                            widget.selection.filterTagIds.contains(t.id),
                        onTap: () => _onTagTap(t.id),
                      );
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: AppSpacing.paddingXs,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _NavTile(
                    icon: PhosphorIconsDuotone.database,
                    label: 'Database',
                    count: 0,
                    showCount: false,
                    selected: false,
                    onTap: widget.onOpenDatabaseInfo,
                  ),
                  _NavTile(
                    icon: PhosphorIconsRegular.trash,
                    label: 'Trash',
                    count: widget.trashCount,
                    selected: widget.selection.mode == NavMode.trash,
                    onTap: () => widget.onSelect(
                      const SidebarSelection(mode: NavMode.trash),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.label,
    required this.count,
    this.showCount = true,
    required this.selected,
    required this.onTap,
  });

  final Object icon;
  final String label;
  final int count;
  final bool showCount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.xs),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: ShapeDecoration(
            color: selected ? AppColors.neutral4 : Colors.transparent,
            shape: ContinuousRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.lg),
            ),
          ),
          child: Row(
            children: [
              PhosphorIcon(
                icon,
                size: 16,
                color: selected ? AppColors.primary9 : AppColors.neutral10,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    color: selected ? AppColors.neutral12 : AppColors.neutral11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
              if (showCount) ...[
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '$count',
                  style: AppTypography.tagline.copyWith(
                    color: selected ? AppColors.primary9 : AppColors.neutral9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
