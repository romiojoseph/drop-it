import '../../core/constants/db_constants.dart';
import '../models/collection_model.dart';
import 'link_repository.dart';
import 'link_repository_internals.dart';

/// Collection queries and mutations.
extension LinkRepositoryCollections on LinkRepository {
  /// Returns active collections with their active weblink counts.
  Future<List<CollectionModel>> getCollections() async {
    final rows = await activeEntitiesWithCount(
      table: DbConstants.tableCollections,
      joinTable: DbConstants.tableCollectionWeblinks,
      fk: 'collection_id',
      entityType: DbConstants.entityCollection,
      orderColumn: 'title',
    );
    if (rows.isEmpty) return const [];
    return rows.map(CollectionModel.fromMap).toList();
  }

  /// Creates a new collection and returns its id.
  Future<int> addCollection({required String title}) async {
    return db.insert(DbConstants.tableCollections, {'title': title.trim()});
  }

  /// Updates an existing collection.
  Future<void> updateCollection({
    required int id,
    required String title,
  }) async {
    await db.update(
      DbConstants.tableCollections,
      {'title': title.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Moves a collection to the trash.
  Future<void> trashCollection(int id) =>
      moveToTrash(DbConstants.entityCollection, id);
}
