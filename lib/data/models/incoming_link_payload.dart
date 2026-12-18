import 'dart:convert';

import '../../core/constants/app_constants.dart';
import '../../core/utils/url_metadata_fetcher.dart';

/// Payload received from the browser extension via the local bridge server.
class IncomingLinkPayload {
  const IncomingLinkPayload({required this.url, this.title, this.description});

  final String url;
  final String? title;
  final String? description;

  static IncomingLinkPayload? fromProtocolArgument(String argument) {
    final uri = Uri.tryParse(argument);
    if (uri == null ||
        uri.scheme != AppConstants.incomingLinkProtocolScheme ||
        uri.host != 'add' ||
        uri.path.isNotEmpty) {
      return null;
    }

    final encodedPayload = uri.queryParameters['payload'];
    if (encodedPayload == null || encodedPayload.length > 24000) return null;

    try {
      final decoded = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(encodedPayload))),
      );
      if (decoded is! Map<String, dynamic>) return null;
      final url = decoded['url'];
      if (url is! String || UrlMetadataFetcher.tryParseWebUrl(url) == null) {
        return null;
      }

      return IncomingLinkPayload(
        url: url,
        title: _protocolTextField(decoded['title'], 1024),
        description: _protocolTextField(decoded['description'], 4096),
      );
    } on FormatException {
      return null;
    }
  }

  static String? _protocolTextField(dynamic value, int maxChars) {
    if (value == null) return null;
    if (value is! String || value.length > maxChars) return null;
    final cleaned = String.fromCharCodes(
      value.runes.where(
        (r) => (r >= 0x20 || r == 0x09 || r == 0x0a || r == 0x0d) && r != 0x7f,
      ),
    ).trim();
    return cleaned.isEmpty ? null : cleaned;
  }
}
