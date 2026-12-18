import '../../../core/widgets/widgets.dart';

/// Structured payload for displaying a user notice.
class NoticePayload {
  const NoticePayload({
    required this.title,
    required this.message,
    required this.variant,
  });

  final String title;
  final String message;
  final AppNoticeVariant variant;
}

/// Formats a count and singular noun with English pluralization.
String plural(int count, String singular, [String? pluralForm]) {
  final word = count == 1 ? singular : (pluralForm ?? '${singular}s');
  return '$count $word';
}

/// Centralized notice strings and variants for home feature actions.
class NoticeMessages {
  NoticeMessages._();

  static NoticePayload starToggled(String title, bool isStarred) => NoticePayload(
    title: isStarred ? 'Starred' : 'Unstarred',
    message: isStarred
        ? 'Added "$title" to Starred.'
        : 'Removed "$title" from Starred.',
    variant: isStarred ? AppNoticeVariant.success : AppNoticeVariant.normal,
  );

  static NoticePayload queueToggled(String title, bool inQueue) => NoticePayload(
    title: inQueue ? 'Added to Reading Queue' : 'Marked as Read',
    message: inQueue
        ? '"$title" added to Reading Queue.'
        : '"$title" marked as read.',
    variant: inQueue ? AppNoticeVariant.info : AppNoticeVariant.success,
  );

  static NoticePayload movedToTrash(String message, {String title = 'Moved to Trash'}) =>
      NoticePayload(
        title: title,
        message: message,
        variant: AppNoticeVariant.danger,
      );

  static NoticePayload restored(String itemTitle, String noticeTitle) =>
      NoticePayload(
        title: noticeTitle,
        message: 'Restored "$itemTitle" from Trash.',
        variant: AppNoticeVariant.success,
      );

  static NoticePayload bulkCategoryUpdated(String categoryLabel, int count) =>
      NoticePayload(
        title: 'Category Updated',
        message: 'Updated category to $categoryLabel for ${plural(count, 'link')}.',
        variant: AppNoticeVariant.success,
      );

  static NoticePayload bulkMovedToTrash(int count, String singularNoun) =>
      NoticePayload(
        title: 'Moved to Trash',
        message: 'Moved ${plural(count, singularNoun)} to Trash.',
        variant: AppNoticeVariant.danger,
      );

  static NoticePayload bulkCollectionsAssigned(int linkCount, int collectionCount) =>
      NoticePayload(
        title: 'Collections Assigned',
        message:
            'Added ${plural(linkCount, 'link')} to ${plural(collectionCount, 'collection')}.',
        variant: AppNoticeVariant.success,
      );

  static NoticePayload bulkTagsAssigned(int tagCount, int linkCount) =>
      NoticePayload(
        title: 'Tags Assigned',
        message:
            'Added ${plural(tagCount, 'tag')} to ${plural(linkCount, 'link')}.',
        variant: AppNoticeVariant.success,
      );
}
