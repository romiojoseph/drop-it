/// Immutable model representing a tag and how many active weblinks use it.
class TagModel {
  const TagModel({
    required this.id,
    required this.name,
    this.itemCount = 0,
  });

  final int id;
  final String name;
  final int itemCount;

  factory TagModel.fromMap(Map<String, Object?> map) {
    return TagModel(
      id: map['id'] as int,
      name: map['name'] as String? ?? '',
      itemCount: (map['item_count'] as int?) ?? 0,
    );
  }
}
