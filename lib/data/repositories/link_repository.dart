import 'package:sqflite_common_ffi/sqflite_ffi.dart';

export '../models/bulk_weblink_input.dart';
export '../models/weblink_sort.dart';
export 'link_repository_collections.dart';
export 'link_repository_domains.dart';
export 'link_repository_tags.dart';
export 'link_repository_trash.dart';
export 'link_repository_weblinks.dart';

/// Data access layer for weblinks, collections, tags, and trash.
///
/// The public API is provided through aggregate extensions declared in the
/// sibling `link_repository_*` files; importing this file keeps every
/// repository method available to callers.
class LinkRepository {
  LinkRepository(this._db);

  final Database _db;

  /// The underlying database, used by the aggregate extensions.
  Database get db => _db;
}
