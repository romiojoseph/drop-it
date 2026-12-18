import '../../../core/constants/app_constants.dart';
import '../../../data/models/collection_model.dart';
import '../../../data/models/domain_group.dart';
import '../../../data/models/tag_model.dart';
import '../../../data/models/weblink.dart';
import 'sidebar_selection.dart';

/// Joins up to [maxItems] names with [separator], appending `+ N more` if longer.
String formatNameList(
  List<String> names, {
  int maxItems = 3,
  String separator = ' + ',
}) {
  if (names.isEmpty) return '';
  if (names.length <= maxItems) {
    return names.join(separator);
  }
  return '${names.take(maxItems).join(separator)}$separator${names.length - maxItems} more';
}

final RegExp _countGroupingRegex = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');

/// Formats an integer count with thousands commas (e.g. `1,234`).
String formatCountLabel(int count) {
  return count.toString().replaceAllMapped(
    _countGroupingRegex,
    (m) => '${m[1]},',
  );
}

/// Computes titles and labels from the current [SidebarSelection] and data.
class SidebarSelectionLabel {
  SidebarSelectionLabel._();

  static String windowTitle({
    required SidebarSelection selection,
    required Set<int> selectedIds,
    required List<Weblink> webLinks,
    required List<CollectionModel> collections,
    required List<TagModel> tags,
    required List<DomainGroup> domainGroups,
  }) {
    if (selectedIds.isNotEmpty) {
      final names = switch (selection.mode) {
        NavMode.collectionsOverview =>
          collections
              .where((c) => selectedIds.contains(c.id))
              .map((c) => c.title)
              .toList(),
        NavMode.tagsOverview =>
          tags
              .where((t) => selectedIds.contains(t.id))
              .map((t) => '#${t.name}')
              .toList(),
        _ =>
          webLinks
              .where((w) => selectedIds.contains(w.id))
              .map((w) => w.title.isNotEmpty ? w.title : w.url)
              .toList(),
      };
      if (names.isNotEmpty) {
        return formatNameList(names);
      }
    }

    if (selection.isCrossFiltering) {
      final names = _crossFilterNames(selection, collections, tags);
      if (names.isNotEmpty) {
        return formatNameList(names);
      }
    }

    return _baseModeLabel(
      selection: selection,
      defaultAllTitle: AppConstants.appTitle,
      collections: collections,
      tags: tags,
      domainGroups: domainGroups,
    );
  }

  static String headerTitle({
    required SidebarSelection selection,
    required int webLinksCount,
    required List<CollectionModel> collections,
    required List<TagModel> tags,
    required List<DomainGroup> domainGroups,
    required int trashCount,
  }) {
    if (selection.isCrossFiltering) {
      final names = _crossFilterNames(
        selection,
        collections,
        tags,
        fallbackCollection: 'Collection',
        fallbackTag: '#tag',
      );
      return names.join(' + ');
    }

    final base = _baseModeLabel(
      selection: selection,
      defaultAllTitle: 'All Links',
      collections: collections,
      tags: tags,
      domainGroups: domainGroups,
    );
    final count = switch (selection.mode) {
      NavMode.collectionsOverview => collections.length,
      NavMode.tagsOverview => tags.length,
      NavMode.trash => trashCount,
      _ => webLinksCount,
    };
    return '$base ($count)';
  }

  static int searchResultCount({
    required SidebarSelection selection,
    required int webLinksCount,
    required int collectionsCount,
    required int tagsCount,
    required int trashCount,
  }) {
    return switch (selection.mode) {
      NavMode.collectionsOverview => collectionsCount,
      NavMode.tagsOverview => tagsCount,
      NavMode.trash => trashCount,
      _ => webLinksCount,
    };
  }

  static List<String> _crossFilterNames(
    SidebarSelection selection,
    List<CollectionModel> collections,
    List<TagModel> tags, {
    String? fallbackCollection,
    String? fallbackTag,
  }) {
    final names = <String>[];
    for (final cId in selection.filterCollectionIds) {
      final match = collections
          .where((c) => c.id == cId)
          .map((c) => c.title)
          .firstOrNull;
      if (match != null) {
        names.add(match);
      } else if (fallbackCollection != null) {
        names.add(fallbackCollection);
      }
    }
    for (final tId in selection.filterTagIds) {
      final match = tags
          .where((t) => t.id == tId)
          .map((t) => '#${t.name}')
          .firstOrNull;
      if (match != null) {
        names.add(match);
      } else if (fallbackTag != null) {
        names.add(fallbackTag);
      }
    }
    return names;
  }

  static String _baseModeLabel({
    required SidebarSelection selection,
    required String defaultAllTitle,
    required List<CollectionModel> collections,
    required List<TagModel> tags,
    required List<DomainGroup> domainGroups,
  }) {
    return switch (selection.mode) {
      NavMode.allLinks => defaultAllTitle,
      NavMode.starred => 'Starred',
      NavMode.readingQueue => 'Reading Queue',
      NavMode.category => AppConstants.labelForCategory(
        selection.category ?? AppConstants.defaultCategory,
      ),
      NavMode.collectionDetail =>
        collections
                .where((c) => c.id == selection.collectionId)
                .map((c) => c.title)
                .firstOrNull ??
            'Collection',
      NavMode.tagDetail =>
        tags
                .where((t) => t.id == selection.tagId)
                .map((t) => '#${t.name}')
                .firstOrNull ??
            'Tag',
      NavMode.domain => selection.domain ?? 'Domain',
      NavMode.domainGroup =>
        domainGroups
                .where((g) => g.id == selection.domainGroupId)
                .map((g) => g.name)
                .firstOrNull ??
            'Domain Group',
      NavMode.collectionsOverview => 'Collections',
      NavMode.tagsOverview => 'Tags',
      NavMode.trash => 'Trash',
    };
  }
}
