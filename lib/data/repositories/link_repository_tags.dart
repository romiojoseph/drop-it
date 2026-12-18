import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/constants/db_constants.dart';
import '../models/tag_model.dart';
import 'link_repository.dart';
import 'link_repository_internals.dart';

/// Tag queries and mutations.
extension LinkRepositoryTags on LinkRepository {
  /// Returns all tags ordered alphabetically with active weblink counts.
  Future<List<TagModel>> getTags() async {
    final rows = await activeEntitiesWithCount(
      table: DbConstants.tableTags,
      joinTable: DbConstants.tableWeblinkTags,
      fk: 'tag_id',
      entityType: DbConstants.entityTag,
      orderColumn: 'name',
    );
    return rows.map(TagModel.fromMap).toList();
  }

  /// Inserts a tag if it does not already exist (restoring it if trashed).
  Future<int> addTag(String name) {
    return db.transaction((txn) => resolveOrCreateTagId(txn, name));
  }

  /// Renames an existing tag.
  Future<void> updateTag(int id, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    await db.update(
      DbConstants.tableTags,
      {'name': trimmed},
      where: 'id = ?',
      whereArgs: [id],
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Moves a tag to the trash.
  Future<void> trashTag(int id) => moveToTrash(DbConstants.entityTag, id);
}
