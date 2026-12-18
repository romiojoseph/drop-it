import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/db_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/domain_utils.dart';
import '../../core/utils/sql_like_escape.dart';
import '../../core/utils/url_metadata_fetcher.dart';
import '../local/db_sql.dart';
import '../models/weblink.dart';
import 'link_repository.dart';
import 'link_repository_internals.dart';

/// Weblink queries and mutations.
extension LinkRepositoryWeblinks on LinkRepository {
  /// Returns active (non-trashed) weblinks hydrated with their collection IDs and tags.
  Future<List<Weblink>> getWeblinks({
    String? category,
    int? collectionId,
    int? tagId,
    Set<int>? filterCollectionIds,
    Set<int>? filterTagIds,
    String? domain,
    int? domainGroupId,
    String? search,
    bool starredOnly = false,
    bool queueOnly = false,
    WeblinkSort sort = WeblinkSort.newest,
    int? limit,
    int? offset,
  }) async {
    final where = <String>[DbSql.notTrashed('w.id', DbConstants.entityWeblink)];
    final args = <Object?>[];

    if (starredOnly) {
      where.add('w.is_starred = 1');
    }

    if (queueOnly) {
      where.add('w.in_queue = 1');
    }

    Map<String, String>? cachedAliases;
    Future<Map<String, String>> loadAliases() async =>
        cachedAliases ??= await getDomainAliases();

    if (domain != null && domain.isNotEmpty) {
      final aliases = await loadAliases();
      final variants = DomainUtils.expandVariants(domain, aliases);
      final placeholders = DbSql.inPlaceholders(variants.length);
      where.add('LOWER(w.domain) IN ($placeholders)');
      args.addAll(variants);
    }

    if (domainGroupId != null) {
      final aliases = await loadAliases();
      final memberRows = await db.query(
        DbConstants.tableDomainGroupMembers,
        columns: ['domain'],
        where: 'group_id = ?',
        whereArgs: [domainGroupId],
      );
      final variants = <String>{};
      for (final row in memberRows) {
        final d = row['domain'] as String? ?? '';
        if (d.isNotEmpty) {
          variants.addAll(DomainUtils.expandVariants(d, aliases));
        }
      }
      if (variants.isEmpty) {
        return const [];
      }
      final placeholders = DbSql.inPlaceholders(variants.length);
      where.add('LOWER(w.domain) IN ($placeholders)');
      args.addAll(variants);
    }

    if (category != null && category.isNotEmpty) {
      where.add('w.category = ?');
      args.add(category);
    }

    if (collectionId != null) {
      where.add(
        'w.id IN (SELECT weblink_id FROM ${DbConstants.tableCollectionWeblinks} WHERE collection_id = ?)',
      );
      args.add(collectionId);
    }

    if (tagId != null) {
      where.add(
        'w.id IN (SELECT weblink_id FROM ${DbConstants.tableWeblinkTags} WHERE tag_id = ?)',
      );
      args.add(tagId);
    }

    final hasColFilter =
        filterCollectionIds != null && filterCollectionIds.isNotEmpty;
    final hasTagFilter = filterTagIds != null && filterTagIds.isNotEmpty;
    if (hasColFilter || hasTagFilter) {
      final orClauses = <String>[];
      if (hasColFilter) {
        final placeholders = DbSql.inPlaceholders(filterCollectionIds.length);
        orClauses.add(
          'w.id IN (SELECT weblink_id FROM ${DbConstants.tableCollectionWeblinks} WHERE collection_id IN ($placeholders))',
        );
        args.addAll(filterCollectionIds);
      }
      if (hasTagFilter) {
        final placeholders = DbSql.inPlaceholders(filterTagIds.length);
        orClauses.add(
          'w.id IN (SELECT weblink_id FROM ${DbConstants.tableWeblinkTags} WHERE tag_id IN ($placeholders))',
        );
        args.addAll(filterTagIds);
      }
      where.add('(${orClauses.join(' OR ')})');
    }

    final trimmedSearch = search?.trim() ?? '';
    final ftsQuery = trimmedSearch.isEmpty
        ? null
        : _buildFtsMatchQuery(trimmedSearch);

    Future<List<Map<String, Object?>>> runQuery({required bool useFts}) {
      final queryWhere = List<String>.from(where);
      final queryArgs = List<Object?>.from(args);

      if (trimmedSearch.isNotEmpty) {
        if (useFts && ftsQuery != null) {
          queryWhere.add(
            'w.id IN (SELECT rowid FROM weblinks_fts WHERE weblinks_fts MATCH ?)',
          );
          queryArgs.add(ftsQuery);
        } else {
          queryWhere.add(
            r'''(w.title LIKE ? ESCAPE '!' OR w.url LIKE ? ESCAPE '!' OR w.domain LIKE ? ESCAPE '!' OR w.description LIKE ? ESCAPE '!' OR w.notes LIKE ? ESCAPE '!' OR w.category LIKE ? ESCAPE '!')''',
          );
          final q = buildLikeSearchPattern(trimmedSearch);
          queryArgs.addAll([q, q, q, q, q, q]);
        }
      }

      final sql = StringBuffer()
        ..writeln('''
        SELECT w.*
        FROM ${DbConstants.tableWeblinks} w
        WHERE ${queryWhere.join(' AND ')}
        ORDER BY ${sort.orderBySql}
        ''');
      if (limit != null) {
        sql.writeln('LIMIT ?');
        queryArgs.add(limit);
        if (offset != null && offset > 0) {
          sql.writeln('OFFSET ?');
          queryArgs.add(offset);
        }
      }
      return db.rawQuery(sql.toString(), queryArgs);
    }

    List<Map<String, Object?>> rows;
    if (ftsQuery != null) {
      try {
        rows = await runQuery(useFts: true);
      } catch (_) {
        // Fall back to LIKE when FTS5 is unavailable on this SQLite build.
        rows = await runQuery(useFts: false);
      }
    } else {
      rows = await runQuery(useFts: false);
    }

    return hydrateWeblinks(rows);
  }

  static final RegExp _ftsWhitespaceRegex = RegExp(r'\s+');

  static String? _buildFtsMatchQuery(String search) {
    final tokens = search
        .split(_ftsWhitespaceRegex)
        .where((t) => t.isNotEmpty)
        .map((t) => '"${t.replaceAll('"', '""')}"*')
        .toList();
    return tokens.isEmpty ? null : tokens.join(' ');
  }

  /// Returns active weblink counts grouped by category.
  Future<Map<String, int>> getCategoryCounts() async {
    final rows = await db.rawQuery('''
      SELECT category, COUNT(*) AS c
      FROM ${DbConstants.tableWeblinks}
      WHERE ${DbSql.notTrashed('id', DbConstants.entityWeblink)}
      GROUP BY category
    ''');

    final counts = <String, int>{};
    for (final row in rows) {
      final cat = row['category'] as String? ?? AppConstants.defaultCategory;
      counts[cat] = (row['c'] as int?) ?? 0;
    }
    return counts;
  }

  /// Returns category counts plus starred/queued/total counts in one table scan.
  Future<
    ({
      Map<String, int> categoryCounts,
      int starredCount,
      int queueCount,
      int total,
    })
  >
  getSidebarCounts() async {
    final rows = await db.rawQuery('''
      SELECT category,
             COUNT(*) AS c,
             SUM(CASE WHEN is_starred = 1 THEN 1 ELSE 0 END) AS starred,
             SUM(CASE WHEN in_queue = 1 THEN 1 ELSE 0 END) AS queued
      FROM ${DbConstants.tableWeblinks}
      WHERE NOT EXISTS (
        SELECT 1 FROM ${DbConstants.tableTrash} t
        WHERE t.entity_type = '${DbConstants.entityWeblink}'
          AND t.entity_id = ${DbConstants.tableWeblinks}.id
      )
      GROUP BY category
    ''');

    final counts = <String, int>{};
    var starred = 0;
    var queued = 0;
    var total = 0;
    for (final row in rows) {
      final category =
          row['category'] as String? ?? AppConstants.defaultCategory;
      final count = (row['c'] as int?) ?? 0;
      counts[category] = count;
      starred += (row['starred'] as int?) ?? 0;
      queued += (row['queued'] as int?) ?? 0;
      total += count;
    }
    return (
      categoryCounts: counts,
      starredCount: starred,
      queueCount: queued,
      total: total,
    );
  }

  /// Inserts a new weblink with optional [collectionIds] and [tagNames].
  Future<int> addWeblink({
    required String title,
    required String url,
    String? description,
    String? notes,
    String category = AppConstants.defaultCategory,
    bool inQueue = false,
    List<int> collectionIds = const [],
    List<String> tagNames = const [],
  }) async {
    final prepared = UrlMetadataFetcher.prepareForStorage(url);
    if (prepared == null) {
      throw ArgumentError.value(url, 'url', 'must be a valid HTTP(S) URL');
    }
    final now = DateFormatter.nowUtcIso();

    return db.transaction((txn) async {
      final weblinkId = await txn.insert(
        DbConstants.tableWeblinks,
        weblinkValues(
          title: title,
          url: prepared.url,
          domain: prepared.domain,
          description: description,
          notes: notes,
          category: category,
          inQueue: inQueue,
          createdAt: now,
          updatedAt: now,
        ),
      );

      await syncCollections(txn, weblinkId, collectionIds);
      await syncTags(
        txn,
        table: DbConstants.tableWeblinkTags,
        fkColumn: 'weblink_id',
        entityId: weblinkId,
        tagNames: tagNames,
      );
      return weblinkId;
    });
  }

  /// Updates an existing weblink and syncs its collections and tags.
  Future<void> updateWeblink({
    required int id,
    required String title,
    required String url,
    String? description,
    String? notes,
    required String category,
    bool? inQueue,
    required List<int> collectionIds,
    required List<String> tagNames,
  }) async {
    final prepared = UrlMetadataFetcher.prepareForStorage(url);
    if (prepared == null) {
      throw ArgumentError.value(url, 'url', 'must be a valid HTTP(S) URL');
    }
    final now = DateFormatter.nowUtcIso();

    await db.transaction((txn) async {
      await txn.update(
        DbConstants.tableWeblinks,
        weblinkValues(
          title: title,
          url: prepared.url,
          domain: prepared.domain,
          description: description,
          notes: notes,
          category: category,
          inQueue: inQueue,
          updatedAt: now,
        ),
        where: 'id = ?',
        whereArgs: [id],
      );

      await syncCollections(txn, id, collectionIds);
      await syncTags(
        txn,
        table: DbConstants.tableWeblinkTags,
        fkColumn: 'weblink_id',
        entityId: id,
        tagNames: tagNames,
      );
    });
  }

  /// Returns normalized URL keys of all existing weblinks for duplicate checks.
  Future<Set<String>> getExistingNormalizedUrls() async {
    final rows = await db.query(
      DbConstants.tableWeblinks,
      columns: ['url'],
      where: DbSql.notTrashed('id', DbConstants.entityWeblink),
    );
    return rows
        .map(
          (r) => UrlMetadataFetcher.normalizeUrlKey(r['url'] as String? ?? ''),
        )
        .where((k) => k.isNotEmpty)
        .toSet();
  }

  /// Inserts multiple new weblinks with shared [category], [collectionIds], and [tagNames].
  Future<int> bulkInsertWeblinks({
    required List<BulkWeblinkInput> items,
    String category = AppConstants.defaultCategory,
    bool inQueue = false,
    List<int> collectionIds = const [],
    List<String> tagNames = const [],
  }) async {
    if (items.isEmpty) return 0;

    final now = DateFormatter.nowUtcIso();
    final uniqueCols = collectionIds.toSet().toList();
    final cleanedTags = normalizeNames(tagNames);

    return db.transaction((txn) async {
      final tagIds = <int>[
        for (final name in cleanedTags) await resolveOrCreateTagId(txn, name),
      ];

      final nextOrderByCol = <int, int>{
        for (final cId in uniqueCols)
          cId: await nextCollectionSortOrder(txn, cId),
      };

      // The weblink insert must stay sequential to obtain its generated id,
      // but all dependent join rows go through a single batch.
      final joinBatch = txn.batch();
      var inserted = 0;
      for (final item in items) {
        final prepared = UrlMetadataFetcher.prepareForStorage(item.url);
        if (prepared == null) continue;
        final weblinkId = await txn.insert(
          DbConstants.tableWeblinks,
          weblinkValues(
            title: item.title,
            url: prepared.url,
            domain: prepared.domain,
            description: item.description,
            notes: null,
            category: category,
            inQueue: inQueue,
            createdAt: now,
            updatedAt: now,
          ),
        );

        for (final cId in uniqueCols) {
          final order = nextOrderByCol[cId] ?? 0;
          joinBatch.insert(DbConstants.tableCollectionWeblinks, {
            'collection_id': cId,
            'weblink_id': weblinkId,
            'sort_order': order,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
          nextOrderByCol[cId] = order + 1;
        }

        for (final tagId in tagIds) {
          joinBatch.insert(DbConstants.tableWeblinkTags, {
            'weblink_id': weblinkId,
            'tag_id': tagId,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }

        inserted++;
      }
      await joinBatch.commit(noResult: true);

      return inserted;
    });
  }

  /// Returns the count of active starred weblinks.
  Future<int> getStarredCount() async {
    final rows = await db.rawQuery('''
      SELECT COUNT(*) AS c
      FROM ${DbConstants.tableWeblinks}
      WHERE is_starred = 1
        AND ${DbSql.notTrashed('id', DbConstants.entityWeblink)}
    ''');
    return (rows.first['c'] as int?) ?? 0;
  }

  /// Returns the count of active weblinks in the Reading Queue.
  Future<int> getQueueCount() async {
    final rows = await db.rawQuery('''
      SELECT COUNT(*) AS c
      FROM ${DbConstants.tableWeblinks}
      WHERE in_queue = 1
        AND ${DbSql.notTrashed('id', DbConstants.entityWeblink)}
    ''');
    return (rows.first['c'] as int?) ?? 0;
  }

  /// Toggles whether a weblink is in the Reading Queue.
  Future<void> toggleQueue(int id, bool inQueue) async {
    await db.update(
      DbConstants.tableWeblinks,
      {'in_queue': inQueue ? 1 : 0, 'updated_at': DateFormatter.nowUtcIso()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Toggles the starred state of a weblink.
  Future<void> toggleStar(int id, bool isStarred) async {
    await db.update(
      DbConstants.tableWeblinks,
      {
        'is_starred': isStarred ? 1 : 0,
        'updated_at': DateFormatter.nowUtcIso(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Moves a weblink to the trash.
  Future<void> trashWeblink(int id) =>
      moveToTrash(DbConstants.entityWeblink, id);

  /// Moves multiple weblinks to the trash in a single transaction.
  Future<void> bulkTrashWeblinks(List<int> ids) async {
    if (ids.isEmpty) return;
    final now = DateFormatter.nowUtcIso();
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final id in ids) {
        batch.insert(DbConstants.tableTrash, {
          'entity_type': DbConstants.entityWeblink,
          'entity_id': id,
          'deleted_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await batch.commit(noResult: true);
    });
  }

  /// Updates category for multiple weblinks.
  Future<void> bulkUpdateCategory(List<int> ids, String category) async {
    await touchWeblinks(db, ids, category: category);
  }

  /// Adds multiple weblinks to [collectionIds] without removing existing ones.
  Future<void> bulkAddCollections(
    List<int> weblinkIds,
    List<int> collectionIds,
  ) async {
    if (weblinkIds.isEmpty || collectionIds.isEmpty) return;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final cId in collectionIds.toSet()) {
        var nextOrder = await nextCollectionSortOrder(txn, cId);
        for (final wId in weblinkIds.toSet()) {
          batch.insert(DbConstants.tableCollectionWeblinks, {
            'collection_id': cId,
            'weblink_id': wId,
            'sort_order': nextOrder++,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
      await batch.commit(noResult: true);
      await touchWeblinks(txn, weblinkIds);
    });
  }

  /// Attaches [tagNames] to multiple weblinks without removing existing tags.
  Future<void> bulkAddTags(List<int> weblinkIds, List<String> tagNames) async {
    final cleaned = normalizeNames(tagNames);
    if (weblinkIds.isEmpty || cleaned.isEmpty) return;

    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final name in cleaned) {
        final tagId = await resolveOrCreateTagId(txn, name);
        for (final wId in weblinkIds.toSet()) {
          batch.insert(DbConstants.tableWeblinkTags, {
            'weblink_id': wId,
            'tag_id': tagId,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
      await batch.commit(noResult: true);
      await touchWeblinks(txn, weblinkIds);
    });
  }
}
