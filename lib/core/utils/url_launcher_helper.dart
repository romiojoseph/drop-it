import 'dart:io';

import 'url_metadata_fetcher.dart';

/// Opens external HTTP/HTTPS URLs in the user's default Windows browser.
class UrlLauncherHelper {
  UrlLauncherHelper._();

  /// Opens [rawUrl] in the system browser if it is a valid HTTP/HTTPS URL.
  static Future<bool> openUrl(String rawUrl) async {
    final uri = UrlMetadataFetcher.tryParseWebUrl(rawUrl);
    if (uri == null) return false;

    if (Platform.isWindows) {
      final result = await Process.run(
        'rundll32',
        ['url.dll,FileProtocolHandler', uri.toString()],
      );
      return result.exitCode == 0;
    }
    return false;
  }
}
