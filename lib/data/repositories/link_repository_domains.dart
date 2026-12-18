import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/constants/db_constants.dart';
import '../../core/utils/domain_utils.dart';
import '../local/db_sql.dart';
import '../models/domain_group.dart';
import '../models/model_mappers.dart';
import 'link_repository.dart';

/// Domain aliases, groups, and per-domain parameter rules.
extension LinkRepositoryDomains on LinkRepository {
  /// Returns active weblink counts grouped by canonical domain (stripping
  /// `www.`/`m.`/`mobile.` and resolving aliases), ordered by count desc.
  Future<List<MapEntry<String, int>>> getDomainCounts({
    Map<String, String>? aliases,
  }) async {
    aliases ??= await getDomainAliases();
    final rows = await db.rawQuery('''
      SELECT domain, COUNT(*) AS c
      FROM ${DbConstants.tableWeblinks}
      WHERE domain IS NOT NULL
        AND domain != ''
        AND ${DbSql.notTrashed('id', DbConstants.entityWeblink)}
      GROUP BY domain
    ''');

    final merged = <String, int>{};
    for (final row in rows) {
      final raw = row['domain'] as String? ?? '';
      final count = (row['c'] as int?) ?? 0;
      if (raw.isEmpty) continue;
      final canonical = DomainUtils.canonicalize(raw, aliases);
      merged[canonical] = (merged[canonical] ?? 0) + count;
    }

    final list = merged.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        return cmp != 0 ? cmp : a.key.compareTo(b.key);
      });
    return list;
  }

  /// Returns saved `alias_domain -> canonical_domain` rules.
  Future<Map<String, String>> getDomainAliases() async {
    final rows = await db.query(
      DbConstants.tableDomainAliases,
      orderBy: 'alias_domain ASC',
    );
    return {
      for (final row in rows)
        (row['alias_domain'] as String).toLowerCase():
            (row['canonical_domain'] as String).toLowerCase(),
    };
  }

  /// Saves or updates a domain alias rule (`alias -> canonical`).
  Future<void> saveDomainAlias({
    required String aliasDomain,
    required String canonicalDomain,
  }) async {
    final alias = DomainUtils.stripSubdomainPrefix(aliasDomain);
    final canonical = DomainUtils.stripSubdomainPrefix(canonicalDomain);
    if (alias.isEmpty || canonical.isEmpty || alias == canonical) return;
    await db.insert(DbConstants.tableDomainAliases, {
      'alias_domain': alias,
      'canonical_domain': canonical,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Deletes a domain alias rule.
  Future<void> deleteDomainAlias(String aliasDomain) async {
    await db.delete(
      DbConstants.tableDomainAliases,
      where: 'alias_domain = ?',
      whereArgs: [DomainUtils.stripSubdomainPrefix(aliasDomain)],
    );
  }

  /// Returns all user-created domain groups with member domains and active counts.
  Future<List<DomainGroup>> getDomainGroups({
    Map<String, String>? aliases,
    List<MapEntry<String, int>>? domainCounts,
  }) async {
    final groups = await db.query(
      DbConstants.tableDomainGroups,
      orderBy: 'name COLLATE NOCASE ASC',
    );
    if (groups.isEmpty) return const [];

    final members = await db.query(DbConstants.tableDomainGroupMembers);
    final counts = Map<String, int>.fromEntries(
      domainCounts ?? await getDomainCounts(aliases: aliases),
    );

    final domainsByGroup = groupRowsBy(
      members,
      (m) => m['group_id'] as int,
      (m) => (m['domain'] as String).toLowerCase(),
    );

    return groups.map((g) {
      final id = g['id'] as int;
      final memberDomains = (domainsByGroup[id] ?? const [])..sort();
      final totalLinks = memberDomains.fold<int>(
        0,
        (sum, d) => sum + (counts[d] ?? 0),
      );
      return DomainGroup.fromMap(
        g,
        domains: memberDomains,
        linkCount: totalLinks,
      );
    }).toList();
  }

  /// Creates or updates a domain group and its member canonical domains.
  Future<int> saveDomainGroup({
    int? id,
    required String name,
    required List<String> domains,
  }) async {
    final cleanName = name.trim();
    final aliases = await getDomainAliases();
    final cleanDomains = domains
        .map((d) => DomainUtils.canonicalize(d, aliases))
        .where((d) => d.isNotEmpty)
        .toSet();

    return db.transaction((txn) async {
      int groupId;
      if (id == null) {
        groupId = await txn.insert(DbConstants.tableDomainGroups, {
          'name': cleanName,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      } else {
        groupId = id;
        await txn.update(
          DbConstants.tableDomainGroups,
          {'name': cleanName},
          where: 'id = ?',
          whereArgs: [groupId],
        );
        await txn.delete(
          DbConstants.tableDomainGroupMembers,
          where: 'group_id = ?',
          whereArgs: [groupId],
        );
      }

      for (final d in cleanDomains) {
        await txn.insert(DbConstants.tableDomainGroupMembers, {
          'group_id': groupId,
          'domain': d,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      return groupId;
    });
  }

  /// Deletes a domain group (member links remain intact).
  Future<void> deleteDomainGroup(int id) async {
    await db.delete(
      DbConstants.tableDomainGroups,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Returns per-domain parameter action overrides (`domain -> {param: 'strip'|'keep'}`).
  Future<Map<String, Map<String, String>>> getDomainParamRules() async {
    final rows = await db.query(DbConstants.tableDomainParamRules);
    final result = <String, Map<String, String>>{};
    for (final row in rows) {
      final domain = (row['domain'] as String? ?? '').toLowerCase();
      final param = (row['param_name'] as String? ?? '').toLowerCase();
      final action = row['action'] as String? ?? DbConstants.paramActionKeep;
      if (domain.isNotEmpty && param.isNotEmpty) {
        result.putIfAbsent(domain, () => {})[param] = action;
      }
    }
    return result;
  }

  /// Saves a user's per-domain parameter rule (`'strip'` or `'keep'`).
  Future<void> saveDomainParamRule({
    required String domain,
    required String paramName,
    required String action,
  }) async {
    final cleanDomain = domain.trim().toLowerCase();
    final cleanParam = paramName.trim().toLowerCase();
    if (cleanDomain.isEmpty || cleanParam.isEmpty) return;
    await db.insert(DbConstants.tableDomainParamRules, {
      'domain': cleanDomain,
      'param_name': cleanParam,
      'action': action,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Deletes a user's per-domain parameter rule.
  Future<void> deleteDomainParamRule({
    required String domain,
    required String paramName,
  }) async {
    final cleanDomain = domain.trim().toLowerCase();
    final cleanParam = paramName.trim().toLowerCase();
    if (cleanDomain.isEmpty || cleanParam.isEmpty) return;
    await db.delete(
      DbConstants.tableDomainParamRules,
      where: 'domain = ? AND param_name = ?',
      whereArgs: [cleanDomain, cleanParam],
    );
  }
}
