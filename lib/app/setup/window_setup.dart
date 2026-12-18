// ignore_for_file: deprecated_member_use

import 'dart:io';

import 'package:window_manager/legacy.dart';

import '../config/app_config.dart';

/// Desktop window lifecycle helpers shared by startup and incoming bridge links.
class WindowSetup {
  WindowSetup._();

  static Future<void> initialize() async {
    if (!Platform.isWindows) return;
    await windowManager.ensureInitialized();
    await windowManager.waitUntilReadyToShow(
      AppConfig.mainWindowOptions,
      () => showAndFocus(maximize: true),
    );
  }

  static Future<void> showAndFocus({bool maximize = false}) async {
    if (!Platform.isWindows) return;
    await windowManager.show();
    if (maximize) {
      await windowManager.maximize();
    }
    await windowManager.focus();
  }
}
