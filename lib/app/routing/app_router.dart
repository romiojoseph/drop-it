import 'package:material_ui/material_ui.dart';

import '../../data/models/incoming_link_payload.dart';
import '../../features/home/views/home_screen.dart';

/// Central application route definitions and route generator.
class AppRouter {
  AppRouter._();

  static const String home = '/';

  static Route<dynamic> onGenerateRoute(
    RouteSettings settings, {
    IncomingLinkPayload? initialIncomingLink,
  }) {
    return switch (settings.name) {
      home || null => MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => HomeScreen(initialIncomingLink: initialIncomingLink),
      ),
      _ => MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => HomeScreen(initialIncomingLink: initialIncomingLink),
      ),
    };
  }
}
