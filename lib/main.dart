import 'package:drop/data/models/incoming_link_payload.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/setup/app_setup.dart';

export 'app/app.dart' show DropApp;

Future<void> main(List<String> arguments) async {
  await AppSetup.initialize();
  IncomingLinkPayload? incomingLink;
  for (final argument in arguments) {
    incomingLink = IncomingLinkPayload.fromProtocolArgument(argument);
    if (incomingLink != null) break;
  }
  runApp(DropApp(initialIncomingLink: incomingLink));
}
