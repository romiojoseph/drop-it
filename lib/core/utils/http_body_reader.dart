import 'dart:async';
import 'dart:typed_data';

enum HttpBodyStatus { ok, tooLarge, timeout, error }

/// Result of reading an HTTP body stream with a hard byte and time limit.
class HttpBodyReadResult {
  const HttpBodyReadResult({required this.status, this.bytes});

  final HttpBodyStatus status;
  final Uint8List? bytes;
}

/// Bounded HTTP stream reader shared by the local bridge server and outbound
/// metadata fetcher.
class HttpBodyReader {
  HttpBodyReader._();

  static Future<HttpBodyReadResult> read(
    Stream<List<int>> stream, {
    required int maxBytes,
    required Duration timeout,
    int contentLength = -1,
    bool drainRemainingOnOverflow = false,
  }) async {
    if (contentLength > maxBytes) {
      if (drainRemainingOnOverflow) {
        await drainBounded(stream, maxBytes: maxBytes * 4);
      }
      return const HttpBodyReadResult(status: HttpBodyStatus.tooLarge);
    }

    final builder = BytesBuilder(copy: false);
    var tooBig = false;
    try {
      await for (final chunk in stream.timeout(timeout)) {
        if (tooBig) continue;
        builder.add(chunk);
        if (builder.length > maxBytes) {
          tooBig = true;
          builder.takeBytes();
          if (!drainRemainingOnOverflow) {
            return const HttpBodyReadResult(status: HttpBodyStatus.tooLarge);
          }
        }
      }
    } on TimeoutException {
      return const HttpBodyReadResult(status: HttpBodyStatus.timeout);
    } catch (_) {
      return const HttpBodyReadResult(status: HttpBodyStatus.error);
    }

    if (tooBig) {
      return const HttpBodyReadResult(status: HttpBodyStatus.tooLarge);
    }
    return HttpBodyReadResult(
      status: HttpBodyStatus.ok,
      bytes: builder.takeBytes(),
    );
  }

  /// Drains at most [maxBytes] from [stream] so peers get a clean response
  /// without buffering unbounded data.
  static Future<void> drainBounded(
    Stream<List<int>> stream, {
    required int maxBytes,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    var drained = 0;
    try {
      await for (final chunk in stream.timeout(timeout)) {
        drained += chunk.length;
        if (drained > maxBytes) break;
      }
    } catch (_) {
      // Peer may have disconnected; caller still completes response.
    }
  }
}
