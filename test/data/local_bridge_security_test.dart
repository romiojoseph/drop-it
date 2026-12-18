import 'package:drop/core/constants/app_constants.dart';
import 'package:drop/core/utils/network_target_guard.dart';
import 'package:drop/data/models/incoming_link_payload.dart';
import 'package:drop/data/services/local_bridge_server.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

void main() {
  group('LocalBridgeServer', () {
    late LocalBridgeServer server;
    late int port;
    final received = <IncomingLinkPayload>[];

    setUp(() async {
      received.clear();
      server = LocalBridgeServer();
      expect(await server.start(received.add, port: 0), isTrue);
      port = server.port!;
    });

    tearDown(() async {
      await server.stop();
    });

    Future<int> postStatus(
      Object body, {
      String? origin,
      String contentType = 'application/json',
    }) => postToBridge(port, body, origin: origin, contentType: contentType);

    test('accepts the pinned extension origin', () async {
      final status = await postStatus(
        {'url': 'https://example.com/page', 'title': 'Example'},
        origin: AppConstants.localBridgeExtensionOrigin,
      );
      expect(status, 200);
      expect(received, hasLength(1));
      expect(received.single.url, 'https://example.com/page');
      expect(received.single.title, 'Example');
    });

    test('accepts callers that send no Origin header', () async {
      final status = await postStatus({'url': 'https://example.com'});
      expect(status, 200);
      expect(received, hasLength(1));
    });

    test('refuses a web page origin and forwards nothing', () async {
      final status = await postStatus(
        {'url': 'https://example.com'},
        origin: 'https://evil.example',
      );
      expect(status, 403);
      expect(received, isEmpty);
    });

    test('requires application/json so a simple form cannot post', () async {
      final status = await postStatus(
        {'url': 'https://example.com'},
        contentType: 'text/plain',
      );
      expect(status, 400);
      expect(received, isEmpty);
    });

    test('caps body size and rejects invalid URLs', () async {
      final tooBig = await postStatus(
        {'url': 'https://example.com/${'a' * (17 * 1024)}'},
      );
      expect(tooBig, 413);

      final invalid = await postStatus({'url': 'javascript:alert(1)'});
      expect(invalid, 400);
      expect(received, isEmpty);
    });

    test('rate-limits repeated posts', () async {
      for (var i = 0; i < 12; i++) {
        expect(await postStatus({'url': 'https://example.com/$i'}), 200);
      }
      expect(await postStatus({'url': 'https://example.com/13'}), 429);
      expect(received, hasLength(12));
    });
  });

  group('NetworkTargetGuard', () {
    test('blocks local and reserved destinations', () {
      for (final url in [
        'http://127.0.0.1/admin',
        'http://localhost:8080/',
        'http://192.168.1.1/',
        'http://10.0.0.5/',
        'http://172.16.0.1/',
        'http://169.254.169.254/latest/meta-data/',
        'http://[::1]/',
        'https://user:pass@example.com/',
      ]) {
        expect(
          NetworkTargetGuard.isPublicHttpTarget(Uri.parse(url)),
          isFalse,
          reason: url,
        );
      }
    });

    test('allows ordinary public HTTP(S) destinations', () {
      for (final url in [
        'https://example.com/page',
        'http://8.8.8.8/',
      ]) {
        expect(
          NetworkTargetGuard.isPublicHttpTarget(Uri.parse(url)),
          isTrue,
          reason: url,
        );
      }
    });
  });
}
