import 'package:flutter_test/flutter_test.dart';

import 'package:drop/core/utils/url_metadata_fetcher.dart';
import 'package:drop/core/utils/url_tracker_cleaner.dart';

import '../test_helpers.dart';

void main() {
  setUpAll(loadClearUrlsRules);

  test('strips UTM and Facebook trackers while keeping functional params', () {
    final res = UrlTrackerCleaner.instance.clean(
      'https://www.youtube.com/watch?v=dQw4w9WgXcQ&si=abc123&utm_source=twitter',
    );
    expect(res.hasChanges, isTrue);
    expect(res.cleanedUrl, 'https://www.youtube.com/watch?v=dQw4w9WgXcQ');
    expect(res.removedParams.map((p) => p.name), containsAll(['si', 'utm_source']));
  });

  test('bypasses signed URLs completely', () {
    const signedUrl =
        'https://bucket.s3.amazonaws.com/file.pdf?X-Amz-Signature=deadbeef&Expires=1700000000&utm_source=app';
    final res = UrlTrackerCleaner.instance.clean(signedUrl);
    expect(res.bypassedSigned, isTrue);
    expect(res.hasChanges, isFalse);
    expect(res.cleanedUrl, signedUrl);
  });

  test('preserves raw encoding of kept query params without re-encoding +', () {
    final res = UrlTrackerCleaner.instance.clean(
      'https://example.com/search?q=flutter+dart&fbclid=xyz999',
    );
    expect(res.cleanedUrl, 'https://example.com/search?q=flutter+dart');
  });

  test('cleans trackers inside fragment while preserving #:~:text=', () {
    final fragRes = UrlTrackerCleaner.instance.clean(
      'https://example.com/post#utm_source=newsletter&section=intro',
    );
    expect(fragRes.cleanedUrl, 'https://example.com/post#section=intro');

    const textFrag = 'https://example.com/post#:~:text=hello%20world';
    final keptText = UrlTrackerCleaner.instance.clean(textFrag);
    expect(keptText.cleanedUrl, textFrag);
  });

  test('respects per-domain user override to keep ref', () {
    final res = UrlTrackerCleaner.instance.clean(
      'https://example.com/docs?ref=sidebar&utm_medium=email',
      domainRules: const {
        'example.com': {'ref': 'keep'},
      },
    );
    expect(res.cleanedUrl, 'https://example.com/docs?ref=sidebar');
    expect(res.removedParams.map((p) => p.name), ['utm_medium']);
  });

  test('normalizeUrlKey strips www/m, trailing slash, trackers, and sorts params', () {
    final k1 = UrlMetadataFetcher.normalizeUrlKey(
      'https://www.example.com/watch/?v=abc123&fbclid=track&t=45',
    );
    final k2 = UrlMetadataFetcher.normalizeUrlKey(
      'https://m.example.com/watch?t=45&v=abc123&utm_source=x',
    );
    expect(k1, k2);
  });
}
