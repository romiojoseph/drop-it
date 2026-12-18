/// Immutable model representing a collection of weblinks.
class CollectionModel {
  const CollectionModel({
    required this.id,
    required this.title,
    this.itemCount = 0,
  });

  final int id;
  final String title;
  final int itemCount;

  factory CollectionModel.fromMap(Map<String, Object?> map) {
    return CollectionModel(
      id: map['id'] as int,
      title: map['title'] as String? ?? '',
      itemCount: (map['item_count'] as int?) ?? 0,
    );
  }
}
