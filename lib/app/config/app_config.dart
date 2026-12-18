// ignore_for_file: deprecated_member_use

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/legacy.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';

/// Application configuration for title, theme, and desktop window options.
class AppConfig {
  AppConfig._();

  static const String appTitle = AppConstants.appTitle;

  static ThemeData get theme {
    // No .ttf is bundled, so prevent cold-start HTTP requests to
    // fonts.gstatic.com; Flutter falls back to the system sans font offline.
    GoogleFonts.config.allowRuntimeFetching = false;
    return AppTheme.darkTheme;
  }

  static const WindowOptions mainWindowOptions = WindowOptions(
    size: Size(1280, 800),
    minimumSize: Size(900, 600),
    center: true,
    backgroundColor: Colors.transparent,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.hidden,
    title: AppConstants.appTitle,
  );
}
