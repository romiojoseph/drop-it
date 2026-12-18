import 'dart:convert';
import 'dart:io';

import 'package:drop/core/constants/db_constants.dart';
import 'package:drop/core/utils/url_metadata_fetcher.dart';
import 'package:drop/data/local/app_database_schema.dart';
import 'package:drop/data/local/db_sql.dart';
import 'package:drop/data/models/domain_group.dart';
import 'package:drop/data/repositories/link_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../test_helpers.dart';

void main() {
  sqfliteFfiInit();

  group('Schema contract and DbSql', () {
    test('AppDatabaseSchema matches DbConstants', () {
      expect(AppDatabaseSchema.version, DbConstants.schemaVersion);

      expect(AppDatabaseSchema.tableWeblinks, DbConstants.tableWeblinks);
      expect(AppDatabaseSchema.tableCollections, DbConstants.tableCollections);
      expect(AppDatabaseSchema.tableTags, DbConstants.tableTags);
      expect(
        AppDatabaseSchema.tableCollectionWeblinks,
        DbConstants.tableCollectionWeblinks,
      );
      expect(AppDatabaseSchema.tableWeblinkTags, DbConstants.tableWeblinkTags);
      expect(AppDatabaseSchema.tableTrash, DbConstants.tableTrash);
      expect(
        AppDatabaseSchema.tableDomainParamRules,
        DbConstants.tableDomainParamRules,
      );
      expect(
        AppDatabaseSchema.tableDomainAliases,
        DbConstants.tableDomainAliases,
      );
      expect(
        AppDatabaseSchema.tableDomainGroups,
        DbConstants.tableDomainGroups,
      );
      expect(
        AppDatabaseSchema.tableDomainGroupMembers,
        DbConstants.tableDomainGroupMembers,
      );
    });

    test('DbSql fragments format and validate inputs', () {
      expect(
        DbSql.trashedIds(DbConstants.entityWeblink),
        "SELECT entity_id FROM trash WHERE entity_type = 'weblink'",
      );
      expect(
        DbSql.notTrashed('w.id', DbConstants.entityWeblink),
        "w.id NOT IN (SELECT entity_id FROM trash WHERE entity_type = 'weblink')",
      );
      expect(
        DbSql.inTrashed('id', DbConstants.entityTag),
        "id IN (SELECT entity_id FROM trash WHERE entity_type = 'tag')",
      );
      expect(DbSql.inPlaceholders(3), '?,?,?');
      expect(() => DbSql.inPlaceholders(0), throwsArgumentError);
      expect(() => DbSql.trashedIds('bogus'), throwsArgumentError);
    });

    test('UrlMetadataFetcher.prepareForStorage validates and extracts domain', () {
      final prepared = UrlMetadataFetcher.prepareForStorage('example.com/path');
      expect(prepared, isNotNull);
      expect(prepared!.url, 'https://example.com/path');
      expect(prepared.domain, 'example.com');

      expect(UrlMetadataFetcher.prepareForStorage('javascript:alert(1)'), isNull);
    });

    test('DomainGroup.fromMap populates fields', () {
      final group = DomainGroup.fromMap(
        {'id': 7, 'name': 'Video'},
        domains: const ['youtube.com'],
        linkCount: 4,
      );
      expect(group.id, 7);
      expect(group.name, 'Video');
      expect(group.domains, ['youtube.com']);
      expect(group.linkCount, 4);
    });
  });

  group('LinkRepository consolidation', () {
    late Database db;
    late LinkRepository repo;

    setUp(() async {
      db = await openTestDatabase();
      repo = LinkRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('addTag resolves, deduplicates, and untrashing restores existing tag', () async {
      final firstId = await repo.addTag('  flutter  ');
      final secondId = await repo.addTag('flutter');
      expect(secondId, firstId);

      await repo.trashTag(firstId);
      expect(await repo.getTags(), isEmpty);

      final restoredId = await repo.addTag('flutter');
      expect(restoredId, firstId);
      final tags = await repo.getTags();
      expect(tags.map((t) => t.name), ['flutter']);
    });

    test('hydrateWeblinks populates collections and tags in active and trash queries', () async {
      final c1 = await repo.addCollection(title: 'Reading');
      final c2 = await repo.addCollection(title: 'Trashed Col');
      final wId = await repo.addWeblink(
        title: 'Dart Docs',
        url: 'https://dart.dev/guides',
        collectionIds: [c1, c2],
        tagNames: ['dart', 'docs', '  dart  '],
      );

      await repo.trashCollection(c2);

      final active = await repo.getWeblinks();
      expect(active, hasLength(1));
      expect(active.single.id, wId);
      expect(active.single.collectionIds, [c1]);
      expect(active.single.tags, ['dart', 'docs']);

      await repo.trashWeblink(wId);
      expect(await repo.getWeblinks(), isEmpty);

      final trash = await repo.getTrashItems();
      expect(trash, hasLength(2));
      final trashedLink = trash.firstWhere(
        (t) => t.entityType == DbConstants.entityWeblink,
      );
      expect(trashedLink.weblink, isNotNull);
      expect(trashedLink.weblink!.collectionIds, [c1]);
      expect(trashedLink.weblink!.tags, ['dart', 'docs']);
    });

    test('bulkAddTags and bulkAddCollections share sort order and tag resolution', () async {
      final cId = await repo.addCollection(title: 'Batch');
      final w1 = await repo.addWeblink(title: 'One', url: 'https://one.example');
      final w2 = await repo.addWeblink(title: 'Two', url: 'https://two.example');

      await repo.bulkAddCollections([w1, w2], [cId]);
      await repo.bulkAddTags([w1, w2], ['alpha', 'beta', 'alpha']);

      final links = await repo.getWeblinks(collectionId: cId);
      expect(links, hasLength(2));
      for (final link in links) {
        expect(link.collectionIds, [cId]);
        expect(link.tags, ['alpha', 'beta']);
      }
    });
  });
}
