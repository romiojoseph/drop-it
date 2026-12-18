import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/constants/db_constants.dart';
import 'app_database_schema.dart';

/// Manages the local SQLite database, schema creation, and migrations.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _db;
  Future<Database>? _opening;

  /// Returns the open [Database] instance, initializing it on first access.
  Future<Database> get database async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    _opening ??= _open()
        .then((db) {
          _db = db;
          return db;
        })
        .whenComplete(() {
          _opening = null;
        });
    return _opening!;
  }

  /// Returns the full file path to the local SQLite database.
  Future<String> getDatabasePath() async {
    final supportDir = await getApplicationSupportDirectory();
    return p.join(supportDir.path, DbConstants.dbFileName);
  }

  Future<Database> _open() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final dbPath = await getDatabasePath();
    await _backupIfUpgradeNeeded(dbPath);

    return openDatabase(
      dbPath,
      version: AppDatabaseSchema.version,
      onConfigure: (db) async {
        // Set busy_timeout first so subsequent PRAGMAs wait instead of
        // immediately throwing SQLITE_BUSY if another process holds a lock.
        await db.execute('PRAGMA busy_timeout = 5000;');
        await db.execute('PRAGMA foreign_keys = ON;');
        // WAL keeps readers and writers from blocking each other; the remaining
        // pragmas cut FFI round-trips and disk syncs for bulk operations.
        await db.execute('PRAGMA journal_mode = WAL;');
        await db.execute('PRAGMA synchronous = NORMAL;');
        await db.execute('PRAGMA temp_store = MEMORY;');
        await db.execute('PRAGMA cache_size = -16000;');
      },
      onCreate: (db, version) async {
        await _createSchema(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Squashed to v1; future schema upgrades will be added here.
      },
      onOpen: (db) async {
        final existing = await db.rawQuery(
          "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'weblinks_fts' LIMIT 1;",
        );
        if (existing.isEmpty) {
          await db.transaction((txn) async {
            await _createFtsIfSupported(txn);
          });
        }
      },
    );
  }

  /// Checks an existing database's `user_version` before `openDatabase` starts
  /// its migration transaction, and creates a self-contained versioned backup
  /// via `VACUUM INTO` (e.g. `dropit_v8.db.bak`) if an upgrade will run.
  Future<void> _backupIfUpgradeNeeded(String dbPath) async {
    if (AppDatabaseSchema.version <= 1 || !File(dbPath).existsSync()) return;
    final probe = await openDatabase(dbPath, singleInstance: false);
    try {
      await probe.execute('PRAGMA busy_timeout = 5000;');
      final rows = await probe.rawQuery('PRAGMA user_version;');
      final currentVersion = (rows.first.values.first as int?) ?? 0;
      if (currentVersion <= 0 || currentVersion >= AppDatabaseSchema.version) {
        return;
      }

      final backupName =
          '${p.basenameWithoutExtension(dbPath)}_v$currentVersion'
          '${p.extension(dbPath)}${DbConstants.backupSuffix}';
      final backupFile = File(p.join(p.dirname(dbPath), backupName));
      final tmpFile = File('${backupFile.path}.tmp');
      try {
        if (backupFile.existsSync() && backupFile.lengthSync() > 0) {
          return;
        }
        if (tmpFile.existsSync()) {
          tmpFile.deleteSync();
        }
        await probe.execute('VACUUM INTO ?;', [tmpFile.path]);
        if (backupFile.existsSync()) {
          backupFile.deleteSync();
        }
        tmpFile.renameSync(backupFile.path);
      } catch (e) {
        debugPrint('Pre-upgrade backup skipped: $e');
        try {
          if (tmpFile.existsSync()) {
            tmpFile.deleteSync();
          }
        } catch (_) {}
      }
    } finally {
      await probe.close();
    }
  }

  /// FTS5 is optional: if the bundled SQLite build lacks it, searches keep
  /// using the existing LIKE queries and the app remains fully functional.
  Future<void> _createFtsIfSupported(DatabaseExecutor db) async {
    final statements = AppDatabaseSchema.createFtsStatements;
    if (statements.isEmpty) return;
    try {
      await db.execute(statements.first);
    } catch (_) {
      return;
    }
    for (final sql in statements.skip(1)) {
      await db.execute(sql);
    }
  }

  Future<void> _createSchema(Database db) async {
    for (final sql in AppDatabaseSchema.createCoreTableStatements) {
      await db.execute(sql);
    }
    await _createDomainManagementTables(db);
    for (final sql in AppDatabaseSchema.createIndexStatements) {
      await db.execute(sql);
    }
    await _createFtsIfSupported(db);
  }

  /// Creates the full schema on an already-opened database (used by tests).
  @visibleForTesting
  Future<void> createSchemaForTest(Database db) => _createSchema(db);

  Future<void> _createDomainManagementTables(Database db) async {
    for (final sql in AppDatabaseSchema.createDomainTableStatements) {
      await db.execute(sql);
    }
  }

  /// Closes the database connection if open.
  Future<void> close() async {
    if (_opening != null) {
      try {
        await _opening;
      } catch (_) {}
    }
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }
}
