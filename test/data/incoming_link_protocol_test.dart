import 'dart:convert';

import 'package:drop/core/constants/app_constants.dart';
import 'package:drop/data/models/incoming_link_payload.dart';
import 'package:flutter_test/flutter_test.dart';

String _protocolArgument(Map<String, Object?> payload, {String? scheme}) {
  final encoded = base64Url
      .encode(utf8.encode(jsonEncode(payload)))
      .replaceAll('=', '');
  return Uri(
    scheme: scheme ?? AppConstants.incomingLinkProtocolScheme,
    host: 'add',
    queryParameters: {'payload': encoded},
  ).toString();
}

void main() {
  group('IncomingLinkPayload.fromProtocolArgument', () {
    test('decodes the link and optional metadata', () {
      final payload = IncomingLinkPayload.fromProtocolArgument(
        _protocolArgument({
          'url': 'https://example.com/a?b=1',
          'title': 'A title',
          'description': 'A description',
        }),
      );

      expect(payload?.url, 'https://example.com/a?b=1');
      expect(payload?.title, 'A title');
      expect(payload?.description, 'A description');
    });

    test('rejects unknown protocols and non-web URLs', () {
      expect(
        IncomingLinkPayload.fromProtocolArgument(
          _protocolArgument({'url': 'https://example.com'}, scheme: 'other'),
        ),
        isNull,
      );
      expect(
        IncomingLinkPayload.fromProtocolArgument(
          _protocolArgument({'url': 'javascript:alert(1)'}),
        ),
        isNull,
      );
    });

    test('rejects malformed or oversized protocol payloads', () {
      expect(
        IncomingLinkPayload.fromProtocolArgument('dropit://add?payload=bad'),
        isNull,
      );
      expect(
        IncomingLinkPayload.fromProtocolArgument(
          'dropit://add?payload=${'a' * 24001}',
        ),
        isNull,
      );
    });
  });
}
