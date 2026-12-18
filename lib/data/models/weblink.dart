import '../../core/constants/app_constants.dart';

/// Immutable model representing a saved weblink and its relations.
class Weblink {
  const Weblink({
    required this.id,
    required this.title,
    required this.url,
    this.domain,
    this.description,
    this.notes,
    required this.category,
    this.isStarred = false,
    this.inQueue = false,
    this.createdAt,
    this.updatedAt,
    this.collectionIds = const [],
    this.tags = const [],
  });

  final int id;
  final String title;
  final String url;
  final String? domain;
  final String? description;
  final String? notes;
  final String category;
  final bool isStarred;
  final bool inQueue;
  final String? createdAt;
  final String? updatedAt;
  final List<int> collectionIds;
  final List<String> tags;

  factory Weblink.fromMap(
    Map<String, Object?> map, {
    List<int> collectionIds = const [],
    List<String> tags = const [],
  }) {
    return Weblink(
      id: map['id'] as int,
      title: map['title'] as String? ?? '',
      url: map['url'] as String? ?? '',
      domain: map['domain'] as String?,
      description: map['description'] as String?,
      notes: map['notes'] as String?,
      category: map['category'] as String? ?? AppConstants.defaultCategory,
      isStarred: ((map['is_starred'] as int?) ?? 0) == 1,
      inQueue: ((map['in_queue'] as int?) ?? 0) == 1,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
      collectionIds: collectionIds,
      tags: tags,
    );
  }
}
