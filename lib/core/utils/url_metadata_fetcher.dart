import 'dart:async' show TimeoutException;
import 'dart:convert';
import 'dart:io' show HttpClient, HttpHeaders;

import 'domain_utils.dart';
import 'http_body_reader.dart';
import 'network_target_guard.dart';
import 'url_tracker_cleaner.dart';

/// Metadata extracted from a web page.
class UrlMetadata {
  const UrlMetadata({this.title, this.description, this.errorReason});

  final String? title;
  final String? description;
  final String? errorReason;

  bool get hasData =>
      (title != null && title!.isNotEmpty) ||
      (description != null && description!.isNotEmpty);
}

/// Fetches and parses `<title>` and meta descriptions from web URLs.
class UrlMetadataFetcher {
  UrlMetadataFetcher._();

  static final RegExp _titleRegex = RegExp(
    r'<title[^>]*>([\s\S]*?)</title>',
    caseSensitive: false,
  );

  static final RegExp _metaTagRegex = RegExp(
    r'<meta\s+[^>]*>',
    caseSensitive: false,
  );

  static final RegExp _attrRegex = RegExp(
    r'''(\w+(?::\w+)?)\s*=\s*(?:"([^"]*)"|'([^']*)')''',
    caseSensitive: false,
  );

  static final RegExp _urlExtractRegex = RegExp(
    r'https?://[^\s<>"\x27\]\)]+',
    caseSensitive: false,
  );

  static final RegExp _trailingPunctuationRegex = RegExp(r'[.,;:!?]+$');
  static final RegExp _lineBreakRegex = RegExp(r'[\r\n]+');
  static final RegExp _trailingSlashesRegex = RegExp(r'/+$');
  static final RegExp _whitespaceRegex = RegExp(r'\s+');

  /// Metadata past the `<head>` block is almost never useful; cap the scan to
  /// this many characters when a page has no explicit `</head>`.
  static const int _maxMetaScanChars = 64 * 1024;

  /// Extracts and deduplicates all HTTP/HTTPS URLs from [rawText] (or bare domain lines).
  static List<String> extractUrls(String rawText, {bool deduplicate = true}) {
    final seenKeys = <String>{};
    final result = <String>[];

    void tryAdd(String candidate) {
      final normalized = normalizeUrl(candidate);
      final uri = Uri.tryParse(normalized);
      if (uri == null ||
          (!uri.isScheme('http') && !uri.isScheme('https')) ||
          uri.host.isEmpty) {
        return;
      }
      final key = normalizeUrlKey(normalized);
      if (!deduplicate || seenKeys.add(key)) {
        result.add(normalized);
      }
    }

    for (final match in _urlExtractRegex.allMatches(rawText)) {
      var url = match.group(0) ?? '';
      url = url.replaceFirst(_trailingPunctuationRegex, '');
      tryAdd(url);
    }

    // Fallback: check individual lines for bare domains (e.g. "example.com").
    for (final line in rawText.split(_lineBreakRegex)) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty &&
          !trimmed.contains(' ') &&
          !trimmed.startsWith('http://') &&
          !trimmed.startsWith('https://') &&
          trimmed.contains('.')) {
        tryAdd(trimmed);
      }
    }

    return result;
  }

  /// Normalizes a URL for duplicate comparison: strips known trackers, lowercases
  /// scheme/host, strips default ports and `www.`/`m.`/`mobile.`, applies optional
  /// [aliases], strips trailing slashes, and sorts remaining query params.
  static String normalizeUrlKey(
    String rawUrl, {
    Map<String, String> aliases = const {},
  }) {
    final cleaned = UrlTrackerCleaner.instance
        .clean(rawUrl, ignoreUserRules: true)
        .cleanedUrl;
    final trimmed = normalizeUrl(cleaned);
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.host.isEmpty) {
      return trimmed.replaceFirst(_trailingSlashesRegex, '').toLowerCase();
    }

    final scheme = uri.scheme.toLowerCase();
    final host = DomainUtils.canonicalize(uri.host, aliases);
    final path = uri.path.replaceFirst(_trailingSlashesRegex, '');
    final queryParams = Map<String, String>.from(uri.queryParameters);

    final sortedEntries = queryParams.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final sortedQuery = sortedEntries.isEmpty
        ? null
        : sortedEntries
              .map(
                (e) =>
                    '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
              )
              .join('&');

    final defaultPort =
        (scheme == 'http' && uri.port == 80) ||
        (scheme == 'https' && uri.port == 443);

    return Uri(
      scheme: scheme,
      host: host,
      port: (uri.hasPort && !defaultPort) ? uri.port : null,
      path: path,
      query: sortedQuery,
    ).toString();
  }

  /// Normalizes a user-entered URL, adding `https://` if no scheme is given
  /// and the host looks like a valid domain.
  static String normalizeUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (!trimmed.contains(' ') && trimmed.contains('.')) {
      return 'https://$trimmed';
    }
    return trimmed;
  }

  /// Parses and validates a user-entered web URL.
  ///
  /// Unlike [normalizeUrl], this rejects empty or malformed input, non-HTTP(S)
  /// schemes, empty hosts, embedded credentials, control characters and
  /// over-long values. Use it before persisting or opening a URL; keep
  /// [normalizeUrl] for display/deduplication of arbitrary text.
  static Uri? tryParseWebUrl(String rawUrl, {int maxChars = 4096}) {
    final normalized = normalizeUrl(rawUrl);
    if (normalized.isEmpty || normalized.length > maxChars) return null;
    if (normalized.codeUnits.any((c) => c < 0x20 || c == 0x7f)) return null;

    final uri = Uri.tryParse(normalized);
    if (uri == null ||
        (!uri.isScheme('http') && !uri.isScheme('https')) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri;
  }

  /// Extracts a clean domain host from [rawUrl], or `null` if invalid.
  static String? extractDomain(String rawUrl) {
    final normalized = normalizeUrl(rawUrl);
    final uri = Uri.tryParse(normalized);
    if (uri == null || uri.host.isEmpty) return null;
    return uri.host;
  }

  /// Validates [rawUrl] and returns its normalized URL and extracted domain,
  /// or `null` if [rawUrl] is not a valid HTTP(S) web URL.
  static ({String url, String? domain})? prepareForStorage(String rawUrl) {
    final uri = tryParseWebUrl(rawUrl);
    if (uri == null) return null;
    final normalizedUrl = normalizeUrl(rawUrl);
    return (url: normalizedUrl, domain: uri.host.isEmpty ? null : uri.host);
  }

  /// Fetches [rawUrl] and extracts title and description metadata.
  ///
  /// Only public HTTP(S) targets are accepted, including after every redirect.
  /// Redirects are followed manually so each hop can be re-checked, and the
  /// response body is read with a hard byte ceiling.
  /// Fetches [rawUrl] and extracts title and description metadata.
  ///
  /// A short-lived [HttpClient] is created for the call. For several concurrent
  /// fetches, use [fetchWithClient] with a single shared client to keep TCP/TLS
  /// connections alive.
  static Future<UrlMetadata?> fetch(String rawUrl) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      return await fetchWithClient(rawUrl, client);
    } finally {
      client.close(force: true);
    }
  }

  /// Fetches [rawUrl] using a caller-owned [client]. The caller is responsible
  /// for closing the client once all fetches have completed.
  static Future<UrlMetadata?> fetchWithClient(
    String rawUrl,
    HttpClient client,
  ) async {
    final initial = tryParseWebUrl(rawUrl);
    if (initial == null || !NetworkTargetGuard.isPublicHttpTarget(initial)) {
      return null;
    }

    try {
      final fetchResult =
          await NetworkTargetGuard.fetchFollowingPublicRedirects(
            client,
            initial,
            configureRequest: (req) {
              req.headers.set(
                HttpHeaders.userAgentHeader,
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                '(KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
              );
              req.headers.set(
                HttpHeaders.acceptHeader,
                'text/html,application/xhtml+xml',
              );
              req.headers.set(
                HttpHeaders.acceptLanguageHeader,
                'en-US,en;q=0.9',
              );
            },
          );

      switch (fetchResult.failure) {
        case PublicRedirectFailure.tooManyRedirects:
          return const UrlMetadata(
            errorReason: 'Too many redirects (or no Location header) while fetching metadata.',
          );
        case PublicRedirectFailure.unsafeRedirectTarget:
        case PublicRedirectFailure.invalidInitialTarget:
          return const UrlMetadata(
            errorReason: 'Redirect target is not a public HTTP(S) address.',
          );
        case null:
          break;
      }

      final res = fetchResult.response;
      if (res == null) return null;
      final status = res.statusCode;

      if (status == 202 || status == 403 || status == 429) {
        await res.drain<void>();
        return const UrlMetadata(
          errorReason: 'Site blocked automated metadata fetch (anti-bot/WAF).',
        );
      }
      if (status < 200 || status >= 400) {
        await res.drain<void>();
        return UrlMetadata(
          errorReason: 'HTTP $status while fetching metadata.',
        );
      }

      final readResult = await HttpBodyReader.read(
        res,
        maxBytes: NetworkTargetGuard.maxResponseBytes,
        timeout: const Duration(seconds: 6),
        contentLength: res.contentLength,
      );
      switch (readResult.status) {
        case HttpBodyStatus.tooLarge:
          await res.drain<void>();
          return const UrlMetadata(
            errorReason: 'Page is too large to read metadata.',
          );
        case HttpBodyStatus.timeout:
        case HttpBodyStatus.error:
          return const UrlMetadata(
            errorReason: 'Could not reach page (network error or timeout).',
          );
        case HttpBodyStatus.ok:
          break;
      }

      final html = utf8.decode(readResult.bytes!, allowMalformed: true);
      if (html.contains('awsWafCookieDomainList') ||
          html.contains('cf-browser-verification')) {
        return const UrlMetadata(
          errorReason: 'Site blocked automated metadata fetch (anti-bot/WAF).',
        );
      }

      // Metadata lives in <head>. Scan only that block (or a bounded prefix when
      // no </head> is present) instead of the whole, potentially 2 MB, body.
      var scanHtml = html;
      final headEnd = html.toLowerCase().indexOf('</head>');
      if (headEnd != -1) {
        scanHtml = html.substring(0, headEnd + '</head>'.length);
      } else if (scanHtml.length > _maxMetaScanChars) {
        scanHtml = scanHtml.substring(0, _maxMetaScanChars);
      }

      var metadata = _extractMetadataFromHtml(scanHtml);
      if (metadata.title == null &&
          metadata.description == null &&
          !identical(scanHtml, html)) {
        // Unusual pages put metadata outside <head>; fall back to a full scan.
        metadata = _extractMetadataFromHtml(html);
      }

      final title = metadata.title;
      final description = metadata.description;
      if (title == null && description == null) {
        return const UrlMetadata(
          errorReason: 'No title or description metadata found on page.',
        );
      }
      return UrlMetadata(title: title, description: description);
    } on TimeoutException {
      return const UrlMetadata(
        errorReason: 'Could not reach page (network error or timeout).',
      );
    } catch (_) {
      return const UrlMetadata(
        errorReason: 'Could not reach page (network error or timeout).',
      );
    }
  }

  static ({String? title, String? description}) _extractMetadataFromHtml(
    String html,
  ) {
    String? ogTitle;
    String? metaDesc;
    String? ogDesc;

    for (final match in _metaTagRegex.allMatches(html)) {
      final tag = match.group(0) ?? '';
      final attrs = <String, String>{};
      for (final attr in _attrRegex.allMatches(tag)) {
        final key = attr.group(1)?.toLowerCase();
        final val = attr.group(2) ?? attr.group(3);
        if (key != null && val != null) {
          attrs[key] = val;
        }
      }
      final name = (attrs['name'] ?? attrs['property'] ?? '').toLowerCase();
      final content = attrs['content']?.trim();
      if (content == null || content.isEmpty) continue;

      if (name == 'og:title' || name == 'twitter:title') {
        ogTitle ??= _decodeHtml(content);
      } else if (name == 'og:description' || name == 'twitter:description') {
        ogDesc ??= _decodeHtml(content);
      } else if (name == 'description') {
        metaDesc ??= _decodeHtml(content);
      }
    }

    final rawTitle = _titleRegex.firstMatch(html)?.group(1)?.trim();
    final htmlTitle = rawTitle != null && rawTitle.isNotEmpty
        ? _decodeHtml(rawTitle)
        : null;

    return (title: ogTitle ?? htmlTitle, description: ogDesc ?? metaDesc);
  }

  static String _decodeHtml(String input) {
    return input
        .replaceAll(_whitespaceRegex, ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&nbsp;', ' ')
        .trim();
  }
}
