import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/local/app_database.dart';
import 'window_setup.dart';

/// Initializes Flutter bindings, database FFI, and desktop window setup.
class AppSetup {
  AppSetup._();

  static AppDatabase get database => AppDatabase.instance;

  static Future<void> initialize() async {
    WidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    // SQLite FFI is initialized lazily by AppDatabase._open(), which is the
    // single source of truth for database setup (also used by tests).
    await WindowSetup.initialize();
  }
}
