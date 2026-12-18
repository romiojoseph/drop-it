import '../../../core/constants/app_constants.dart';
import '../../../core/constants/db_constants.dart';
import '../../../data/repositories/link_repository.dart';
import 'notice_messages.dart';

/// Pure helpers and repository batch mutations for multi-item selection bars.
class SelectionActions {
  SelectionActions._();

  static Future<NoticePayload?> bulkUpdateCategory(
    LinkRepository? repo,
    Set<int> selectedIds,
    String category,
  ) async {
    if (repo == null || selectedIds.isEmpty) return null;
    final ids = selectedIds.toList();
    await repo.bulkUpdateCategory(ids, category);
    return NoticeMessages.bulkCategoryUpdated(
      AppConstants.labelForCategory(category),
      ids.length,
    );
  }

  static Future<NoticePayload?> bulkTrashWeblinks(
    LinkRepository? repo,
    List<int> ids,
  ) async {
    if (repo == null || ids.isEmpty) return null;
    await repo.bulkTrashWeblinks(ids);
    return NoticeMessages.bulkMovedToTrash(ids.length, 'link');
  }

  static Future<NoticePayload?> bulkTrashCollections(
    LinkRepository? repo,
    List<int> ids,
  ) async {
    if (repo == null || ids.isEmpty) return null;
    await repo.bulkTrashEntities(DbConstants.entityCollection, ids);
    return NoticeMessages.bulkMovedToTrash(ids.length, 'collection');
  }

  static Future<NoticePayload?> bulkTrashTags(
    LinkRepository? repo,
    List<int> ids,
  ) async {
    if (repo == null || ids.isEmpty) return null;
    await repo.bulkTrashEntities(DbConstants.entityTag, ids);
    return NoticeMessages.bulkMovedToTrash(ids.length, 'tag');
  }
}
