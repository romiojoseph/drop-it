import '../../../data/models/collection_model.dart';

/// Pure helpers for toggling taxonomy selections and adding/resolving items.
class TaxonomySelection {
  TaxonomySelection._();

  static void toggleSetItem<T>(Set<T> set, T item, bool selected) {
    if (selected) {
      set.add(item);
    } else {
      set.remove(item);
    }
  }

  /// Adds [rawName] to [availableTagNames] (sorted) and [selectedTags] if
  /// non-empty. Returns `true` if a tag was added.
  static bool addCustomTag(
    String rawName, {
    required List<String> availableTagNames,
    required Set<String> selectedTags,
  }) {
    final name = rawName.trim();
    if (name.isEmpty) return false;
    if (!availableTagNames.contains(name)) {
      availableTagNames
        ..add(name)
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    }
    selectedTags.add(name);
    return true;
  }

  /// Selects an existing collection matching [rawTitle] (case-insensitively)
  /// or creates one via [createCollection] and selects it.
  static Future<int?> addOrSelectCollection({
    required String rawTitle,
    required List<CollectionModel> collections,
    required Set<int> selectedCollectionIds,
    required Future<int?> Function(String title) createCollection,
  }) async {
    final title = rawTitle.trim();
    if (title.isEmpty) return null;

    final existing = collections
        .where((c) => c.title.toLowerCase() == title.toLowerCase())
        .firstOrNull;
    if (existing != null) {
      selectedCollectionIds.add(existing.id);
      return existing.id;
    }

    final id = await createCollection(title);
    if (id == null) return null;
    selectedCollectionIds.add(id);
    return id;
  }
}
