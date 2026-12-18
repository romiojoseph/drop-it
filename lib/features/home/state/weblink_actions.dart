import '../../../data/models/weblink.dart';
import '../../../data/repositories/link_repository.dart';
import 'notice_messages.dart';

/// Shared single-item weblink mutations used by cards, inspector, and trash views.
class WeblinkActions {
  WeblinkActions._();

  static Future<NoticePayload?> toggleStar(
    LinkRepository? repo,
    Weblink weblink,
  ) async {
    if (repo == null) return null;
    final next = !weblink.isStarred;
    await repo.toggleStar(weblink.id, next);
    return NoticeMessages.starToggled(weblink.title, next);
  }

  static Future<NoticePayload?> toggleQueue(
    LinkRepository? repo,
    Weblink weblink,
  ) async {
    if (repo == null) return null;
    final next = !weblink.inQueue;
    await repo.toggleQueue(weblink.id, next);
    return NoticeMessages.queueToggled(weblink.title, next);
  }

  static Future<NoticePayload?> trashWeblink(
    LinkRepository? repo,
    Weblink weblink,
  ) async {
    if (repo == null) return null;
    await repo.trashWeblink(weblink.id);
    return NoticeMessages.movedToTrash('Moved "${weblink.title}" to Trash.');
  }

  static Future<NoticePayload?> restoreFromTrash(
    LinkRepository? repo, {
    required String entityType,
    required int entityId,
    required String title,
    required String noticeTitle,
  }) async {
    if (repo == null) return null;
    await repo.restoreFromTrash(entityType, entityId);
    return NoticeMessages.restored(title, noticeTitle);
  }
}
