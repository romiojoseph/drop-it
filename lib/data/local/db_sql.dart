import '../../core/constants/db_constants.dart';

/// Shared SQL fragment builders for trash filtering, `IN (...)` lists, and
/// orphan/bulk-delete cleanup.
class DbSql {
  DbSql._();

  static const Set<String> _validEntityTypes = {
    DbConstants.entityWeblink,
    DbConstants.entityCollection,
    DbConstants.entityTag,
  };

  static void _assertEntityType(String entityType) {
    if (!_validEntityTypes.contains(entityType)) {
      throw ArgumentError.value(
        entityType,
        'entityType',
        'must be one of $_validEntityTypes',
      );
    }
  }

  /// Returns a subquery selecting trashed entity IDs for [entityType].
  static String trashedIds(String entityType) {
    _assertEntityType(entityType);
    return "SELECT entity_id FROM ${DbConstants.tableTrash} WHERE entity_type = '$entityType'";
  }

  /// Returns a predicate excluding trashed rows for [column] and [entityType].
  static String notTrashed(String column, String entityType) =>
      '$column NOT IN (${trashedIds(entityType)})';

  /// Returns a predicate matching trashed rows for [column] and [entityType].
  static String inTrashed(String column, String entityType) =>
      '$column IN (${trashedIds(entityType)})';

  /// Returns `count` comma-separated `?` placeholders for SQL `IN (...)` lists.
  static String inPlaceholders(int count) {
    if (count <= 0) {
      throw ArgumentError.value(count, 'count', 'must be > 0');
    }
    return List.filled(count, '?').join(',');
  }

  /// Returns a `DELETE` statement removing orphan rows from a join table.
  static String deleteOrphanedJoinRowsSql({
    required String joinTable,
    required String leftFk,
    required String leftTable,
    required String rightFk,
    required String rightTable,
  }) {
    return '''
      DELETE FROM $joinTable
      WHERE $leftFk NOT IN (SELECT id FROM $leftTable)
         OR $rightFk NOT IN (SELECT id FROM $rightTable)
    ''';
  }

  /// Returns a `DELETE` statement removing trash entries whose target row is gone.
  static String deleteOrphanedTrashRowsSql() {
    return '''
      DELETE FROM ${DbConstants.tableTrash}
      WHERE (entity_type = '${DbConstants.entityWeblink}' AND entity_id NOT IN (SELECT id FROM ${DbConstants.tableWeblinks}))
         OR (entity_type = '${DbConstants.entityCollection}' AND entity_id NOT IN (SELECT id FROM ${DbConstants.tableCollections}))
         OR (entity_type = '${DbConstants.entityTag}' AND entity_id NOT IN (SELECT id FROM ${DbConstants.tableTags}))
    ''';
  }
}
