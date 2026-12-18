import 'package:drop/core/utils/url_metadata_fetcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('tryParseWebUrl', () {
    test('accepts valid HTTP(S) URLs and bare domains', () {
      for (final raw in [
        'https://example.com/path?q=1',
        'http://example.com',
        'example.com',
        'http://127.0.0.1:8080/x',
      ]) {
        final uri = UrlMetadataFetcher.tryParseWebUrl(raw);
        expect(uri, isNotNull, reason: raw);
        expect(uri!.host, isNotEmpty, reason: raw);
        expect(uri.userInfo, isEmpty, reason: raw);
      }
    });

    test('rejects malformed, non-web, and unsafe input', () {
      for (final raw in [
        '',
        'javascript:alert(1)',
        'http://',
        'https://user:pass@example.com/',
        'not a url',
        'example',
        'https://example.com/\npath',
        'a' * 5000,
      ]) {
        expect(
          UrlMetadataFetcher.tryParseWebUrl(raw),
          isNull,
          reason: raw,
        );
      }
    });

    test('normalizes bare domains to https', () {
      final uri = UrlMetadataFetcher.tryParseWebUrl('example.com');
      expect(uri!.scheme, 'https');
      expect(uri.host, 'example.com');
    });
  });
}
