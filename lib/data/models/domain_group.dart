/// Immutable model representing a user-defined domain group (e.g. Social Media).
class DomainGroup {
  const DomainGroup({
    required this.id,
    required this.name,
    this.domains = const [],
    this.linkCount = 0,
  });

  final int id;
  final String name;
  final List<String> domains;
  final int linkCount;

  factory DomainGroup.fromMap(
    Map<String, Object?> map, {
    List<String> domains = const [],
    int linkCount = 0,
  }) {
    return DomainGroup(
      id: map['id'] as int,
      name: map['name'] as String? ?? '',
      domains: domains,
      linkCount: linkCount,
    );
  }
}
