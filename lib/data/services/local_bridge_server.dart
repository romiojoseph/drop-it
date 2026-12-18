import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../core/constants/app_constants.dart';
import '../../core/utils/http_body_reader.dart';
import '../../core/utils/url_metadata_fetcher.dart';
import '../models/incoming_link_payload.dart';

/// Lightweight loopback HTTP server (`127.0.0.1`) that receives links from the
/// Chrome/Edge browser extension.
///
/// Only the pinned extension origin may call it. Web pages always send an
/// `Origin` header on cross-origin requests and cannot use
/// `Content-Type: application/json` without a preflight, which is refused for
/// every origin except the extension. Any client without an `Origin` header
/// (including the extension when it has host permission for this address) is
/// accepted, but still has to pass payload validation and rate limiting.
class LocalBridgeServer {
  static const int _maxBodyBytes = 16 * 1024;
  static const int _maxUrlChars = 4096;
  static const int _maxTitleChars = 1024;
  static const int _maxDescriptionChars = 4096;
  static const int _maxRequestsPerMinute = 12;
  static const Duration _rateWindow = Duration(minutes: 1);
  static const Duration _bodyTimeout = Duration(seconds: 5);

  HttpServer? _server;
  final List<DateTime> _recentRequests = [];

  /// Bound port, exposed mainly for tests that bind with port `0`.
  int? get port => _server?.port;

  /// Starts listening on `127.0.0.1` port [AppConstants.localBridgePort].
  /// Returns `false` if binding the port fails.
  Future<bool> start(
    void Function(IncomingLinkPayload payload) onLinkReceived, {
    int? port,
  }) async {
    if (_server != null) return true;

    try {
      _server = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        port ?? AppConstants.localBridgePort,
      );
    } catch (_) {
      return false;
    }

    _server!.listen((request) async {
      // Reject before mirroring any CORS headers: this also stops a hostile
      // page from getting a successful preflight and then sending a POST.
      if (!_isAllowedOrigin(request.headers.value('Origin'))) {
        await _closeWith(request, 403, drain: true);
        return;
      }
      _addCorsHeaders(request.response, request.headers.value('Origin'));

      if (request.method == 'OPTIONS') {
        await _closeWith(request, 204);
        return;
      }

      if (request.method == 'GET' && request.uri.path == '/health') {
        final response = request.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'status': 'ok'}));
        await response.close();
        return;
      }

      if (request.method != 'POST' || request.uri.path != '/add') {
        await _closeWith(request, 404, drain: true);
        return;
      }

      ContentType? contentType;
      try {
        contentType = request.headers.contentType;
      } catch (_) {
        // Malformed Content-Type header is treated as a bad request below.
      }
      if (contentType == null ||
          contentType.mimeType.toLowerCase() != 'application/json') {
        await _closeWith(request, 400, drain: true);
        return;
      }

      if (!_consumeRateLimit()) {
        await _closeWith(request, 429, drain: true);
        return;
      }

      final decoded = await _readJsonBody(request);
      if (decoded == null) {
        // _readJsonBody sets 413/408/400 itself where appropriate.
        await _closeWith(request, request.response.statusCode);
        return;
      }

      final url = _field(decoded['url'], _maxUrlChars, isUrl: true);
      if (url == null) {
        await _closeWith(request, 400);
        return;
      }

      onLinkReceived(
        IncomingLinkPayload(
          url: url,
          title: _field(decoded['title'], _maxTitleChars),
          description: _field(decoded['description'], _maxDescriptionChars),
        ),
      );

      final response = request.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({'ok': true}));
      await response.close();
    });

    return true;
  }

  Future<Map<String, dynamic>?> _readJsonBody(HttpRequest request) async {
    final readResult = await HttpBodyReader.read(
      request,
      maxBytes: _maxBodyBytes,
      timeout: _bodyTimeout,
      contentLength: request.contentLength,
      drainRemainingOnOverflow: true,
    );
    switch (readResult.status) {
      case HttpBodyStatus.tooLarge:
        request.response.statusCode = 413;
        return null;
      case HttpBodyStatus.timeout:
        request.response.statusCode = 408;
        return null;
      case HttpBodyStatus.error:
        request.response.statusCode = 400;
        return null;
      case HttpBodyStatus.ok:
        break;
    }

    try {
      final decoded = jsonDecode(utf8.decode(readResult.bytes!));
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // Fall through to the bad-request status below.
    }
    request.response.statusCode = 400;
    return null;
  }

  /// Returns a trimmed, bounded, control-character-free string, or `null`.
  String? _field(dynamic value, int maxChars, {bool isUrl = false}) {
    if (value == null) return null;
    final text = value.toString().trim();
    if (text.isEmpty || text.length > maxChars) return null;

    if (isUrl) {
      return UrlMetadataFetcher.tryParseWebUrl(
        text,
        maxChars: _maxUrlChars,
      ) == null
          ? null
          : text;
    }

    final cleaned = String.fromCharCodes(
      text.runes.where(
        (r) => (r >= 0x20 || r == 0x09 || r == 0x0a || r == 0x0d) && r != 0x7f,
      ),
    ).trim();
    return cleaned.isEmpty ? null : cleaned;
  }

  bool _isAllowedOrigin(String? origin) {
    if (origin == null || origin.isEmpty) return true;
    final withSlash = origin.endsWith('/') ? origin : '$origin/';
    return withSlash == AppConstants.localBridgeExtensionOrigin;
  }

  void _addCorsHeaders(HttpResponse response, String? origin) {
    final allowedOrigin = (origin == null || origin.isEmpty)
        ? AppConstants.localBridgeExtensionOrigin
        : origin;
    response.headers
      ..set('Access-Control-Allow-Origin', allowedOrigin)
      ..set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
      ..set('Access-Control-Allow-Headers', 'Content-Type')
      ..set('Vary', 'Origin');
  }

  bool _consumeRateLimit() {
    final now = DateTime.now();
    _recentRequests.removeWhere(
      (time) => now.difference(time) >= _rateWindow,
    );
    if (_recentRequests.length >= _maxRequestsPerMinute) return false;
    _recentRequests.add(now);
    return true;
  }

  Future<void> _closeWith(
    HttpRequest request,
    int status, {
    bool drain = false,
  }) async {
    if (drain) {
      await HttpBodyReader.drainBounded(request, maxBytes: _maxBodyBytes * 4);
    }
    request.response.statusCode = status;
    await request.response.close();
  }

  /// Stops the local bridge server.
  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }
}
