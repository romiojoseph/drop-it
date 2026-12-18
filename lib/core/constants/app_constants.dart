// GENERATED CODE - DO NOT MODIFY BY HAND.
// Source: config/bridge_contract.json, config/categories.json
// Generator: tool/generate_bridge_contract.dart

/// Application-wide constants and category definitions.
class AppConstants {
  AppConstants._();

  static const String appTitle = 'Drop It!';
  static const int localBridgePort = 47832;
  static const String incomingLinkProtocolScheme = 'dropit';

  /// The only browser origin allowed to use the local bridge. This ID comes
  /// from the `key` field in `browser_extension/manifest.json`, so every
  /// builder gets the same extension ID regardless of the load path.
  static const String localBridgeExtensionOrigin =
      'chrome-extension://njbacdioojppboplflbfjefnnpojaboi/';

  static const String defaultCategory = 'unsorted';

  static const List<String> categories = [
    'unsorted',
    'notes',
    'highlights',
    'links',
    'articles',
    'images',
    'videos',
    'documents',
    'audios',
  ];

  static const Map<String, String> categoryLabels = {
    'unsorted': 'Unsorted',
    'notes': 'Notes',
    'highlights': 'Highlights',
    'links': 'Links',
    'articles': 'Articles',
    'images': 'Images',
    'videos': 'Videos',
    'documents': 'Documents',
    'audios': 'Audios',
  };

  /// Returns a human-readable label for a [category] key.
  static String labelForCategory(String category) {
    return categoryLabels[category] ?? category;
  }
}
