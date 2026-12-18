/// Groups SQLite result [rows] into lists keyed by [keyOf].
Map<K, List<V>> groupRowsBy<K, V>(
  Iterable<Map<String, Object?>> rows,
  K Function(Map<String, Object?> row) keyOf,
  V Function(Map<String, Object?> row) valueOf,
) {
  final grouped = <K, List<V>>{};
  for (final row in rows) {
    grouped.putIfAbsent(keyOf(row), () => []).add(valueOf(row));
  }
  return grouped;
}
