import 'dart:io'
    show
        HttpClient,
        HttpClientRequest,
        HttpClientResponse,
        HttpHeaders,
        InternetAddress,
        InternetAddressType;

enum PublicRedirectFailure {
  invalidInitialTarget,
  unsafeRedirectTarget,
  tooManyRedirects,
}

/// Outcome of [NetworkTargetGuard.fetchFollowingPublicRedirects].
class PublicFetchResult {
  const PublicFetchResult({this.uri, this.response, this.failure});

  final Uri? uri;
  final HttpClientResponse? response;
  final PublicRedirectFailure? failure;
}

/// Best-effort guard for outbound HTTP(S) targets.
///
/// This blocks literal loopback/private/link-local/reserved addresses and
/// common local hostnames. It cannot see the IP a DNS name resolves to (the
/// HTTP client resolves it internally), so it is not a defense against DNS
/// rebinding; it mainly prevents user- or extension-supplied URLs from
/// reaching local services directly.
class NetworkTargetGuard {
  NetworkTargetGuard._();

  static final RegExp _linkLocalIPv6Pattern = RegExp(r'^fe[89ab]');
  static const int maxRedirects = 3;
  static const int maxResponseBytes = 2 * 1024 * 1024;

  /// Fetches [initial] while manually following up to [maxRedirects] hops and
  /// validating every hop with [isPublicHttpTarget].
  static Future<PublicFetchResult> fetchFollowingPublicRedirects(
    HttpClient client,
    Uri initial, {
    int maxHops = maxRedirects,
    Duration requestTimeout = const Duration(seconds: 6),
    void Function(HttpClientRequest request)? configureRequest,
  }) async {
    if (!isPublicHttpTarget(initial)) {
      return const PublicFetchResult(
        failure: PublicRedirectFailure.invalidInitialTarget,
      );
    }

    var uri = initial;
    for (var hop = 0; hop <= maxHops; hop++) {
      final req = await client.getUrl(uri);
      req.followRedirects = false;
      configureRequest?.call(req);

      final res = await req.close().timeout(requestTimeout);
      final status = res.statusCode;

      if (status >= 300 && status < 400) {
        final location = res.headers.value(HttpHeaders.locationHeader);
        await res.drain<void>();
        if (location == null || location.isEmpty || hop == maxHops) {
          return PublicFetchResult(
            uri: uri,
            failure: PublicRedirectFailure.tooManyRedirects,
          );
        }
        final next = uri.resolve(location);
        if (!isPublicHttpTarget(next)) {
          return PublicFetchResult(
            uri: uri,
            failure: PublicRedirectFailure.unsafeRedirectTarget,
          );
        }
        uri = next;
        continue;
      }

      return PublicFetchResult(uri: uri, response: res);
    }

    return PublicFetchResult(
      uri: uri,
      failure: PublicRedirectFailure.tooManyRedirects,
    );
  }

  static bool isPublicHttpTarget(Uri uri) {
    if (!uri.isScheme('http') && !uri.isScheme('https')) return false;
    if (uri.host.isEmpty || uri.userInfo.isNotEmpty) return false;

    final host = uri.host.toLowerCase();
    if (host == 'localhost' ||
        host.endsWith('.localhost') ||
        host.endsWith('.local') ||
        host.endsWith('.internal')) {
      return false;
    }

    final address = InternetAddress.tryParse(host);
    if (address == null) return true; // DNS name; see class comment.

    if (address.isLoopback || address.isLinkLocal || address.isMulticast) {
      return false;
    }

    return address.type == InternetAddressType.IPv4
        ? _isPublicIPv4(address.address)
        : _isPublicIPv6(address.address);
  }

  static bool _isPublicIPv4(String address) {
    final parts = address.split('.');
    if (parts.length != 4) return false;
    final bytes = <int>[];
    for (final part in parts) {
      final value = int.tryParse(part);
      if (value == null || value < 0 || value > 255) return false;
      bytes.add(value);
    }
    final a = bytes[0];
    final b = bytes[1];
    final c = bytes[2];

    // 0/8, 10/8, 127/8, 169.254/16, 172.16/12, 192.168/16,
    // 192.0.0/24, 198.18/15 and 224/4.
    if (a == 0 || a == 10 || a == 127 || a >= 224) return false;
    if (a == 169 && b == 254) return false;
    if (a == 172 && b >= 16 && b <= 31) return false;
    if (a == 192 && b == 168) return false;
    if (a == 192 && b == 0 && c == 0) return false;
    if (a == 198 && (b == 18 || b == 19)) return false;
    return true;
  }

  static bool _isPublicIPv6(String address) {
    final lower = address.toLowerCase();
    if (lower == '::' || lower == '::1') return false;
    // fc00::/7 unique-local and fe80::/10 link-local.
    if (lower.startsWith('fc') || lower.startsWith('fd')) return false;
    if (_linkLocalIPv6Pattern.hasMatch(lower)) return false;

    // IPv4-mapped forms such as ::ffff:127.0.0.1.
    final mappedIndex = lower.indexOf('::ffff:');
    if (mappedIndex != -1) {
      final suffix = lower.substring(mappedIndex + 7);
      if (suffix.contains('.')) return _isPublicIPv4(suffix);
      final groups = suffix.split(':');
      if (groups.length >= 2) {
        final high = int.tryParse(groups[0], radix: 16) ?? 0;
        final low = int.tryParse(groups[1], radix: 16) ?? 0;
        return _isPublicIPv4(
          '${high >> 8}.${high & 0xff}.${low >> 8}.${low & 0xff}',
        );
      }
      return false;
    }
    return true;
  }
}
