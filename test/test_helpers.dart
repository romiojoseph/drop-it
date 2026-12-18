import 'dart:convert';
import 'dart:io';

import 'package:drop/core/utils/url_tracker_cleaner.dart';
import 'package:drop/data/local/app_database.dart';
import 'package:drop/data/local/app_database_schema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Pumps [child] inside a minimal `MaterialApp` + `Scaffold` shell.
Future<void> pumpInScaffold(WidgetTester tester, Widget child) {
  return tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
}

/// Posts a JSON [body] to the local bridge server at `127.0.0.1:[port]/add`
/// and returns the HTTP status code.
Future<int> postToBridge(
  int port,
  Object body, {
  String? origin,
  String contentType = 'application/json',
}) async {
  final client = HttpClient();
  try {
    final request = await client.post('127.0.0.1', port, '/add');
    if (origin != null) request.headers.set('Origin', origin);
    request.headers.contentType = ContentType.parse(contentType);
    request.write(jsonEncode(body));
    final response = await request.close();
    await response.drain<void>();
    return response.statusCode;
  } finally {
    client.close(force: true);
  }
}

/// Loads the bundled ClearURLs rule set into [UrlTrackerCleaner.instance].
void loadClearUrlsRules() {
  final jsonStr = File('assets/rules/clearurls.min.json').readAsStringSync();
  UrlTrackerCleaner.instance.loadFromJsonString(jsonStr);
}

/// Opens an in-memory SQLite database initialized with the full app schema.
Future<Database> openTestDatabase() {
  sqfliteFfiInit();
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: AppDatabaseSchema.version,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON;'),
      onCreate: (db, _) => AppDatabase.instance.createSchemaForTest(db),
    ),
  );
}
