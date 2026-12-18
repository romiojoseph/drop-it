import 'dart:convert';
import 'dart:io';

/// Generates Dart bridge/category constants and browser extension contract
/// fields from `config/bridge_contract.json` and `config/categories.json`.
void main() {
  final root = Directory.current.path;
  final bridgeFile = File('$root/config/bridge_contract.json');
  final categoriesFile = File('$root/config/categories.json');

  if (!bridgeFile.existsSync() || !categoriesFile.existsSync()) {
    stderr.writeln(
      'Run from repository root. Missing config/bridge_contract.json or config/categories.json.',
    );
    exitCode = 1;
    return;
  }

  final bridge =
      jsonDecode(bridgeFile.readAsStringSync()) as Map<String, dynamic>;
  final categoriesConfig =
      jsonDecode(categoriesFile.readAsStringSync()) as Map<String, dynamic>;

  final port = bridge['port'] as int;
  final protocolScheme = bridge['protocol_scheme'] as String;
  final origin = bridge['origin'] as String;
  final key = bridge['key'] as String;
  final permissions = (bridge['permissions'] as List<dynamic>).cast<String>();
  final hostPermissions = (bridge['host_permissions'] as List<dynamic>)
      .cast<String>();
  final shortcut = bridge['shortcut'] as Map<String, dynamic>;
  final shortcutDefault = shortcut['default'] as String;
  final shortcutDescription = shortcut['description'] as String;

  final defaultCategory = categoriesConfig['defaultCategory'] as String;
  final categoryEntries = (categoriesConfig['categories'] as List<dynamic>)
      .cast<Map<String, dynamic>>();

  if (!categoryEntries.any((e) => e['key'] == defaultCategory)) {
    stderr.writeln(
      'defaultCategory "$defaultCategory" is not present in categories list.',
    );
    exitCode = 1;
    return;
  }

  _writeAppConstants(
    File('$root/lib/core/constants/app_constants.dart'),
    port: port,
    protocolScheme: protocolScheme,
    origin: origin,
    defaultCategory: defaultCategory,
    categoryEntries: categoryEntries,
  );

  _updateManifest(
    File('$root/browser_extension/manifest.json'),
    key: key,
    permissions: permissions,
    hostPermissions: hostPermissions,
    shortcutDefault: shortcutDefault,
    shortcutDescription: shortcutDescription,
  );

  _updateBackgroundJs(
    File('$root/browser_extension/background.js'),
    port: port,
  );
  _updateNativeHost(
    File('$root/windows/runner/native_host.cpp'),
    protocolScheme: protocolScheme,
  );

  stdout.writeln('Generated bridge contract and category constants.');
}

void _writeAppConstants(
  File target, {
  required int port,
  required String protocolScheme,
  required String origin,
  required String defaultCategory,
  required List<Map<String, dynamic>> categoryEntries,
}) {
  final buffer = StringBuffer()
    ..writeln('// GENERATED CODE - DO NOT MODIFY BY HAND.')
    ..writeln('// Source: config/bridge_contract.json, config/categories.json')
    ..writeln('// Generator: tool/generate_bridge_contract.dart')
    ..writeln()
    ..writeln('/// Application-wide constants and category definitions.')
    ..writeln('class AppConstants {')
    ..writeln('  AppConstants._();')
    ..writeln()
    ..writeln("  static const String appTitle = 'Drop It!';")
    ..writeln('  static const int localBridgePort = $port;')
    ..writeln(
      "  static const String incomingLinkProtocolScheme = '$protocolScheme';",
    )
    ..writeln()
    ..writeln(
      '  /// The only browser origin allowed to use the local bridge. This ID comes',
    )
    ..writeln(
      '  /// from the `key` field in `browser_extension/manifest.json`, so every',
    )
    ..writeln(
      '  /// builder gets the same extension ID regardless of the load path.',
    )
    ..writeln('  static const String localBridgeExtensionOrigin =')
    ..writeln("      '$origin';")
    ..writeln()
    ..writeln("  static const String defaultCategory = '$defaultCategory';")
    ..writeln()
    ..writeln('  static const List<String> categories = [');

  for (final entry in categoryEntries) {
    final key = entry['key'] as String;
    buffer.writeln("    '$key',");
  }

  buffer
    ..writeln('  ];')
    ..writeln()
    ..writeln('  static const Map<String, String> categoryLabels = {');

  for (final entry in categoryEntries) {
    final key = entry['key'] as String;
    final label = entry['label'] as String;
    buffer.writeln("    '$key': '$label',");
  }

  buffer
    ..writeln('  };')
    ..writeln()
    ..writeln('  /// Returns a human-readable label for a [category] key.')
    ..writeln('  static String labelForCategory(String category) {')
    ..writeln('    return categoryLabels[category] ?? category;')
    ..writeln('  }')
    ..writeln('}');

  target.writeAsStringSync(buffer.toString());
}

void _updateManifest(
  File target, {
  required String key,
  required List<String> permissions,
  required List<String> hostPermissions,
  required String shortcutDefault,
  required String shortcutDescription,
}) {
  final manifest =
      jsonDecode(target.readAsStringSync()) as Map<String, dynamic>;
  manifest['key'] = key;
  manifest['permissions'] = permissions;
  manifest['host_permissions'] = hostPermissions;
  final commands =
      (manifest['commands'] as Map<String, dynamic>? ?? <String, dynamic>{});
  commands['_execute_action'] = {
    'suggested_key': {'default': shortcutDefault},
    'description': shortcutDescription,
  };
  manifest['commands'] = commands;

  const encoder = JsonEncoder.withIndent('  ');
  target.writeAsStringSync(encoder.convert(manifest));
}

void _updateBackgroundJs(File target, {required int port}) {
  final content = target.readAsStringSync();
  final pattern = RegExp(r"const BRIDGE_URL = 'http://127\.0\.0\.1:\d+/add';");
  if (!pattern.hasMatch(content)) {
    throw StateError('Could not find BRIDGE_URL declaration in ${target.path}');
  }
  target.writeAsStringSync(
    content.replaceFirst(
      pattern,
      "const BRIDGE_URL = 'http://127.0.0.1:$port/add';",
    ),
  );
}

void _updateNativeHost(File target, {required String protocolScheme}) {
  final content = target.readAsStringSync();
  final pattern = RegExp(r'L"[A-Za-z][A-Za-z0-9+.-]*://add\?payload="');
  if (!pattern.hasMatch(content)) {
    throw StateError(
      'Could not find incoming-link URI prefix in ${target.path}',
    );
  }
  target.writeAsStringSync(
    content.replaceFirst(pattern, 'L"$protocolScheme://add?payload="'),
  );
}
