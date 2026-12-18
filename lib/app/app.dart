import 'package:material_ui/material_ui.dart';

import '../data/models/incoming_link_payload.dart';
import '../data/repositories/link_repository.dart';
import '../features/home/views/home_screen.dart';
import 'config/app_config.dart';
import 'routing/app_router.dart';

/// Root application widget configured with [AppConfig.theme] and [AppRouter].
class DropApp extends StatelessWidget {
  const DropApp({
    super.key,
    this.repository,
    this.homeBuilder,
    this.initialIncomingLink,
  });

  /// When set, the home route uses this repository instead of opening the
  /// on-disk database, keeping widget tests isolated from user data.
  final LinkRepository? repository;

  /// Optional route builder override for hermetic widget tests.
  final WidgetBuilder? homeBuilder;
  final IncomingLinkPayload? initialIncomingLink;

  @override
  Widget build(BuildContext context) {
    final RouteFactory routeFactory;
    if (homeBuilder != null) {
      routeFactory = (settings) =>
          MaterialPageRoute<void>(settings: settings, builder: homeBuilder!);
    } else if (repository != null) {
      routeFactory = (settings) => MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => HomeScreen(repository: repository, startBridge: false),
      );
    } else {
      routeFactory = (settings) => AppRouter.onGenerateRoute(
        settings,
        initialIncomingLink: initialIncomingLink,
      );
    }

    return MaterialApp(
      title: AppConfig.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppConfig.theme,
      initialRoute: AppRouter.home,
      onGenerateRoute: routeFactory,
    );
  }
}
