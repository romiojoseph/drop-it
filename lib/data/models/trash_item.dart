import '../../core/constants/db_constants.dart';
import 'collection_model.dart';
import 'tag_model.dart';
import 'weblink.dart';

/// Immutable model representing a trashed weblink, collection, or tag.
class TrashItem {
  const TrashItem({
    required this.trashId,
    required this.entityType,
    required this.entityId,
    required this.title,
    this.subtitle,
    required this.deletedAt,
    this.weblink,
    this.collection,
    this.tag,
  });

  final int trashId;
  final String entityType;
  final int entityId;
  final String title;
  final String? subtitle;
  final String deletedAt;
  final Weblink? weblink;
  final CollectionModel? collection;
  final TagModel? tag;

  factory TrashItem.fromMap(
    Map<String, Object?> map, {
    Weblink? weblink,
    CollectionModel? collection,
    TagModel? tag,
  }) {
    return TrashItem(
      trashId: map['trash_id'] as int,
      entityType: map['entity_type'] as String? ?? '',
      entityId: map['entity_id'] as int,
      title: map['title'] as String? ?? DbConstants.unknownTitle,
      subtitle: map['subtitle'] as String?,
      deletedAt: map['deleted_at'] as String? ?? '',
      weblink: weblink,
      collection: collection,
      tag: tag,
    );
  }
}
