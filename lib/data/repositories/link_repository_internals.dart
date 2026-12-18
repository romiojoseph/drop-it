import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/constants/db_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../local/db_sql.dart';
import '../models/weblink.dart';
import 'link_repository.dart';

/// Splits [ids] into slices small enough to stay below SQLite's bind-variable
/// limit (conservatively 500 per statement).
List<List<int>> _chunkIds(List<int> ids, [int size = 500]) {
  if (ids.length <= size) return [ids];
  final chunks = <List<int>>[];
  for (var i = 0; i < ids.length; i += size) {
    chunks.add(ids.sublist(i, (i + size > ids.length ? ids.length : i + size)));
  }
  return chunks;
}

/// Internal helpers shared by the [LinkRepository] aggregate extensions.
extension LinkRepositoryInternals on LinkRepository {
  Future<void> moveToTrash(String entityType, int entityId) async {
    await db.insert(DbConstants.tableTrash, {
      'entity_type': entityType,
      'entity_id': entityId,
      'deleted_at': DateFormatter.nowUtcIso(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  /// Trims, drops empty entries, and deduplicates [names] preserving order.
  List<String> normalizeNames(Iterable<String> names) {
    return names
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .toSet()
        .toList();
  }

  /// Looks up an existing tag by exact trimmed name (restoring it from trash
  /// if needed) or inserts a new tag row inside [txn].
  Future<int> resolveOrCreateTagId(Transaction txn, String rawName) async {
    final name = rawName.trim();
    final existing = await txn.query(
      DbConstants.tableTags,
      columns: ['id'],
      where: 'name = ?',
      whereArgs: [name],
    );
    if (existing.isNotEmpty) {
      final tagId = existing.first['id'] as int;
      await txn.delete(
        DbConstants.tableTrash,
        where: 'entity_type = ? AND entity_id = ?',
        whereArgs: [DbConstants.entityTag, tagId],
      );
      return tagId;
    }
    return txn.insert(DbConstants.tableTags, {'name': name});
  }

  Future<Map<int, List<int>>> fetchCollectionIdsForWeblinks(
    List<int> ids,
  ) async {
    if (ids.isEmpty) return const {};
    final result = <int, List<int>>{};
    for (final chunk in _chunkIds(ids)) {
      final placeholders = DbSql.inPlaceholders(chunk.length);
      final rows = await db.rawQuery('''
        SELECT cw.weblink_id, cw.collection_id
        FROM ${DbConstants.tableCollectionWeblinks} cw
        WHERE cw.weblink_id IN ($placeholders)
          AND ${DbSql.notTrashed('cw.collection_id', DbConstants.entityCollection)}
        ORDER BY cw.sort_order ASC
        ''', chunk);
      for (final row in rows) {
        (result[row['weblink_id'] as int] ??= <int>[]).add(
          row['collection_id'] as int,
        );
      }
    }
    return result;
  }

  Future<Map<int, List<String>>> fetchTagsForEntities({
    required String table,
    required String fkColumn,
    required List<int> ids,
  }) async {
    if (ids.isEmpty) return const {};
    final result = <int, List<String>>{};
    for (final chunk in _chunkIds(ids)) {
      final placeholders = DbSql.inPlaceholders(chunk.length);
      final rows = await db.rawQuery('''
        SELECT jt.$fkColumn AS entity_id, t.name
        FROM $table jt
        JOIN ${DbConstants.tableTags} t ON t.id = jt.tag_id
        WHERE jt.$fkColumn IN ($placeholders)
          AND ${DbSql.notTrashed('t.id', DbConstants.entityTag)}
        ORDER BY t.name COLLATE NOCASE ASC
        ''', chunk);
      for (final row in rows) {
        (result[row['entity_id'] as int] ??= <String>[]).add(
          row['name'] as String,
        );
      }
    }
    return result;
  }

  /// Hydrates raw `weblinks` rows with their active collection IDs and tag names.
  Future<List<Weblink>> hydrateWeblinks(
    Iterable<Map<String, Object?>> rows,
  ) async {
    final rowList = rows.toList();
    if (rowList.isEmpty) return const [];

    final weblinkIds = rowList.map((r) => r['id'] as int).toList();
    // Kept sequential: sqflite serializes operations on one connection, and
    // concurrent rawQuery calls deadlock under fake-async test clocks.
    final collectionsMap = await fetchCollectionIdsForWeblinks(weblinkIds);
    final tagsMap = await fetchTagsForEntities(
      table: DbConstants.tableWeblinkTags,
      fkColumn: 'weblink_id',
      ids: weblinkIds,
    );

    return rowList.map((row) {
      final id = row['id'] as int;
      return Weblink.fromMap(
        row,
        collectionIds: collectionsMap[id] ?? const [],
        tags: tagsMap[id] ?? const [],
      );
    }).toList();
  }

  /// Builds the column map for inserting or updating a `weblinks` row.
  Map<String, Object?> weblinkValues({
    required String title,
    required String url,
    required String? domain,
    String? description,
    String? notes,
    required String category,
    bool? inQueue,
    String? createdAt,
    required String updatedAt,
  }) {
    return {
      'title': title.trim(),
      'url': url,
      'domain': domain,
      'description': nullableTrim(description),
      'notes': nullableTrim(notes),
      'category': category,
      if (inQueue != null) 'in_queue': inQueue ? 1 : 0,
      'created_at': ?createdAt,
      'updated_at': updatedAt,
    };
  }

  Future<List<Map<String, Object?>>> activeEntitiesWithCount({
    required String table,
    required String joinTable,
    required String fk,
    required String entityType,
    required String orderColumn,
  }) {
    // Set-based aggregation: one LEFT JOIN + GROUP BY replaces a correlated
    // COUNT subquery per entity. NOT EXISTS uses the trash UNIQUE index.
    return db.rawQuery('''
      SELECT e.*, COUNT(w.id) AS item_count
      FROM $table e
      LEFT JOIN $joinTable j ON j.$fk = e.id
      LEFT JOIN ${DbConstants.tableWeblinks} w
        ON w.id = j.weblink_id
        AND NOT EXISTS (
          SELECT 1 FROM ${DbConstants.tableTrash} tw
          WHERE tw.entity_type = '${DbConstants.entityWeblink}'
            AND tw.entity_id = w.id
        )
      WHERE NOT EXISTS (
        SELECT 1 FROM ${DbConstants.tableTrash} te
        WHERE te.entity_type = '$entityType' AND te.entity_id = e.id
      )
      GROUP BY e.id
      ORDER BY e.$orderColumn COLLATE NOCASE ASC
    ''');
  }

  Future<Map<int, T>> entitiesByIdWithCount<T>({
    required String table,
    required String joinTable,
    required String fk,
    required List<int> ids,
    required T Function(Map<String, Object?> row) fromMap,
  }) async {
    if (ids.isEmpty) return const {};
    final result = <int, T>{};
    for (final chunk in _chunkIds(ids)) {
      final placeholders = DbSql.inPlaceholders(chunk.length);
      final rows = await db.rawQuery('''
        SELECT e.*,
          (
            SELECT COUNT(*)
            FROM $joinTable j
            WHERE j.$fk = e.id
          ) AS item_count
        FROM $table e
        WHERE e.id IN ($placeholders)
      ''', chunk);
      for (final row in rows) {
        result[row['id'] as int] = fromMap(row);
      }
    }
    return result;
  }

  Future<int> nextCollectionSortOrder(Transaction txn, int collectionId) async {
    final maxRow = await txn.rawQuery(
      'SELECT COALESCE(MAX(sort_order) + 1, 0) AS next_order FROM ${DbConstants.tableCollectionWeblinks} WHERE collection_id = ?',
      [collectionId],
    );
    return (maxRow.first['next_order'] as int?) ?? 0;
  }

  Future<void> touchWeblinks(
    DatabaseExecutor executor,
    List<int> ids, {
    String? category,
    String? now,
  }) async {
    if (ids.isEmpty) return;
    final timestamp = now ?? DateFormatter.nowUtcIso();
    for (final chunk in _chunkIds(ids)) {
      final placeholders = DbSql.inPlaceholders(chunk.length);
      if (category != null) {
        await executor.rawUpdate(
          '''
          UPDATE ${DbConstants.tableWeblinks}
          SET category = ?, updated_at = ?
          WHERE id IN ($placeholders)
          ''',
          [category, timestamp, ...chunk],
        );
      } else {
        await executor.rawUpdate(
          'UPDATE ${DbConstants.tableWeblinks} SET updated_at = ? WHERE id IN ($placeholders)',
          [timestamp, ...chunk],
        );
      }
    }
  }

  Future<void> syncCollections(
    Transaction txn,
    int weblinkId,
    List<int> collectionIds,
  ) async {
    await txn.delete(
      DbConstants.tableCollectionWeblinks,
      where: 'weblink_id = ?',
      whereArgs: [weblinkId],
    );
    final batch = txn.batch();
    var order = 0;
    for (final cId in collectionIds.toSet()) {
      batch.insert(DbConstants.tableCollectionWeblinks, {
        'collection_id': cId,
        'weblink_id': weblinkId,
        'sort_order': order++,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  Future<void> syncTags(
    Transaction txn, {
    required String table,
    required String fkColumn,
    required int entityId,
    required List<String> tagNames,
  }) async {
    await txn.delete(table, where: '$fkColumn = ?', whereArgs: [entityId]);

    final tagIds = <int>[];
    for (final name in normalizeNames(tagNames)) {
      tagIds.add(await resolveOrCreateTagId(txn, name));
    }
    final batch = txn.batch();
    for (final tagId in tagIds) {
      batch.insert(table, {
        fkColumn: entityId,
        'tag_id': tagId,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  String? nullableTrim(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
