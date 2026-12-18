enum NavMode {
  allLinks,
  starred,
  readingQueue,
  category,
  domain,
  domainGroup,
  collectionDetail,
  tagDetail,
  collectionsOverview,
  tagsOverview,
  trash,
}

/// Active sidebar selection state.
class SidebarSelection {
  const SidebarSelection({
    required this.mode,
    this.category,
    this.domain,
    this.domainGroupId,
    this.collectionId,
    this.tagId,
    this.filterCollectionIds = const {},
    this.filterTagIds = const {},
  });

  final NavMode mode;
  final String? category;
  final String? domain;
  final int? domainGroupId;
  final int? collectionId;
  final int? tagId;
  final Set<int> filterCollectionIds;
  final Set<int> filterTagIds;

  bool get isCrossFiltering =>
      filterCollectionIds.isNotEmpty || filterTagIds.isNotEmpty;

  bool get isWeblinksView =>
      mode == NavMode.allLinks ||
      mode == NavMode.starred ||
      mode == NavMode.readingQueue ||
      mode == NavMode.category ||
      mode == NavMode.domain ||
      mode == NavMode.domainGroup ||
      mode == NavMode.collectionDetail ||
      mode == NavMode.tagDetail;

  /// Returns a cross-filtering selection with collection [id] toggled.
  SidebarSelection toggleFilterCollection(int id) {
    final nextCols = _seededCollectionFilters();
    final nextTags = _seededTagFilters();
    if (!nextCols.add(id)) {
      nextCols.remove(id);
    }
    return SidebarSelection(
      mode: NavMode.allLinks,
      filterCollectionIds: nextCols,
      filterTagIds: nextTags,
    );
  }

  /// Returns a cross-filtering selection with tag [id] toggled.
  SidebarSelection toggleFilterTag(int id) {
    final nextCols = _seededCollectionFilters();
    final nextTags = _seededTagFilters();
    if (!nextTags.add(id)) {
      nextTags.remove(id);
    }
    return SidebarSelection(
      mode: NavMode.allLinks,
      filterCollectionIds: nextCols,
      filterTagIds: nextTags,
    );
  }

  Set<int> _seededCollectionFilters() => {
    ...filterCollectionIds,
    if (mode == NavMode.collectionDetail && collectionId != null) collectionId!,
  };

  Set<int> _seededTagFilters() => {
    ...filterTagIds,
    if (mode == NavMode.tagDetail && tagId != null) tagId!,
  };

  @override
  bool operator ==(Object other) {
    return other is SidebarSelection &&
        other.mode == mode &&
        other.category == category &&
        other.domain == domain &&
        other.domainGroupId == domainGroupId &&
        other.collectionId == collectionId &&
        other.tagId == tagId &&
        _sameIds(other.filterCollectionIds, filterCollectionIds) &&
        _sameIds(other.filterTagIds, filterTagIds);
  }

  @override
  int get hashCode => Object.hash(
    mode,
    category,
    domain,
    domainGroupId,
    collectionId,
    tagId,
    Object.hashAllUnordered(filterCollectionIds),
    Object.hashAllUnordered(filterTagIds),
  );

  static bool _sameIds(Set<int> a, Set<int> b) =>
      a.length == b.length && a.containsAll(b);
}
