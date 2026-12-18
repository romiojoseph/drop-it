import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/constants/db_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../local/db_sql.dart';
import '../models/collection_model.dart';
import '../models/tag_model.dart';
import '../models/trash_item.dart';
import '../models/weblink.dart';
import 'link_repository.dart';
import 'link_repository_internals.dart';

/// Trash, restore, and database maintenance operations.
extension LinkRepositoryTrash on LinkRepository {
  /// Returns trashed weblinks, collections, and tags, hydrated with full card data.
  Future<List<TrashItem>> getTrashItems() async {
    final rows = await db.rawQuery('''
      SELECT t.id AS trash_id, t.entity_type, t.entity_id, t.deleted_at,
             COALESCE(w.title, c.title, tg.name, '${DbConstants.unknownTitle}') AS title,
             COALESCE(w.domain, w.url) AS subtitle
      FROM ${DbConstants.tableTrash} t
      LEFT JOIN ${DbConstants.tableWeblinks} w
        ON t.entity_type = '${DbConstants.entityWeblink}' AND t.entity_id = w.id
      LEFT JOIN ${DbConstants.tableCollections} c
        ON t.entity_type = '${DbConstants.entityCollection}' AND t.entity_id = c.id
      LEFT JOIN ${DbConstants.tableTags} tg
        ON t.entity_type = '${DbConstants.entityTag}' AND t.entity_id = tg.id
      ORDER BY t.deleted_at DESC
    ''');

    if (rows.isEmpty) return const [];

    final weblinkIds = <int>[];
    final collectionIds = <int>[];
    final tagIds = <int>[];
    for (final row in rows) {
      final type = row['entity_type'] as String?;
      final id = row['entity_id'] as int?;
      if (id == null) continue;
      if (type == DbConstants.entityWeblink) {
        weblinkIds.add(id);
      } else if (type == DbConstants.entityCollection) {
        collectionIds.add(id);
      } else if (type == DbConstants.entityTag) {
        tagIds.add(id);
      }
    }

    final weblinksById = <int, Weblink>{};
    if (weblinkIds.isNotEmpty) {
      final placeholders = DbSql.inPlaceholders(weblinkIds.length);
      final wRows = await db.rawQuery(
        'SELECT * FROM ${DbConstants.tableWeblinks} WHERE id IN ($placeholders)',
        weblinkIds,
      );
      for (final weblink in await hydrateWeblinks(wRows)) {
        weblinksById[weblink.id] = weblink;
      }
    }

    final collectionsById = await entitiesByIdWithCount(
      table: DbConstants.tableCollections,
      joinTable: DbConstants.tableCollectionWeblinks,
      fk: 'collection_id',
      ids: collectionIds,
      fromMap: CollectionModel.fromMap,
    );

    final tagsById = await entitiesByIdWithCount(
      table: DbConstants.tableTags,
      joinTable: DbConstants.tableWeblinkTags,
      fk: 'tag_id',
      ids: tagIds,
      fromMap: TagModel.fromMap,
    );

    return rows.map((row) {
      final type = row['entity_type'] as String?;
      final entityId = row['entity_id'] as int;
      return TrashItem.fromMap(
        row,
        weblink: type == DbConstants.entityWeblink
            ? weblinksById[entityId]
            : null,
        collection: type == DbConstants.entityCollection
            ? collectionsById[entityId]
            : null,
        tag: type == DbConstants.entityTag ? tagsById[entityId] : null,
      );
    }).toList();
  }

  /// Returns the number of trashed entities without hydrating any of them.
  Future<int> getTrashCount() async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM ${DbConstants.tableTrash}',
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  /// Restores a trashed weblink, collection, or tag.
  Future<void> restoreFromTrash(String entityType, int entityId) async {
    await db.delete(
      DbConstants.tableTrash,
      where: 'entity_type = ? AND entity_id = ?',
      whereArgs: [entityType, entityId],
    );
  }

  /// Moves several collections or tags to the trash in one transaction.
  Future<void> bulkTrashEntities(String entityType, List<int> ids) async {
    if (ids.isEmpty) return;
    final now = DateFormatter.nowUtcIso();
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final id in ids) {
        batch.insert(DbConstants.tableTrash, {
          'entity_type': entityType,
          'entity_id': id,
          'deleted_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await batch.commit(noResult: true);
    });
  }

  /// Permanently deletes all trashed items, clears trash, and compacts the DB.
  Future<void> emptyTrash() async {
    await db.transaction((txn) async {
      await txn.delete(
        DbConstants.tableWeblinks,
        where: DbSql.inTrashed('id', DbConstants.entityWeblink),
      );
      await txn.delete(
        DbConstants.tableCollections,
        where: DbSql.inTrashed('id', DbConstants.entityCollection),
      );
      await txn.delete(
        DbConstants.tableTags,
        where: DbSql.inTrashed('id', DbConstants.entityTag),
      );
      await txn.delete(DbConstants.tableTrash);
    });

    // A full VACUUM rewrites the whole file; only pay for it when the freelist
    // is meaningfully large (e.g. after emptying a large trash).
    final freelistRows = await db.rawQuery('PRAGMA freelist_count;');
    final freelist = (freelistRows.first.values.first as int?) ?? 0;
    if (freelist > 64) {
      await db.execute('VACUUM;');
    }
  }

  /// Checks SQLite file integrity and removes any orphan relation/trash rows.
  Future<({bool isHealthy, int orphansRemoved})> checkAndRepair() async {
    final integrityRows = await db.rawQuery('PRAGMA integrity_check;');
    final integrityResult = integrityRows.isNotEmpty
        ? (integrityRows.first.values.first?.toString().toLowerCase() ?? '')
        : '';
    final isHealthy = integrityResult == 'ok';

    var removed = 0;
    await db.transaction((txn) async {
      removed += await txn.rawDelete(
        DbSql.deleteOrphanedJoinRowsSql(
          joinTable: DbConstants.tableCollectionWeblinks,
          leftFk: 'collection_id',
          leftTable: DbConstants.tableCollections,
          rightFk: 'weblink_id',
          rightTable: DbConstants.tableWeblinks,
        ),
      );
      removed += await txn.rawDelete(
        DbSql.deleteOrphanedJoinRowsSql(
          joinTable: DbConstants.tableWeblinkTags,
          leftFk: 'weblink_id',
          leftTable: DbConstants.tableWeblinks,
          rightFk: 'tag_id',
          rightTable: DbConstants.tableTags,
        ),
      );
      removed += await txn.rawDelete(DbSql.deleteOrphanedTrashRowsSql());
    });

    return (isHealthy: isHealthy, orphansRemoved: removed);
  }
}
