import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../constants/db_constants.dart';
import 'network_target_guard.dart';

/// Represents a parameter stripped or flagged during URL cleaning.
class RemovedParamInfo {
  const RemovedParamInfo({
    required this.name,
    required this.rawSegment,
    required this.isUncertain,
    required this.sourceLabel,
  });

  final String name;
  final String rawSegment;
  final bool isUncertain;
  final String sourceLabel;
}

/// Result returned by [UrlTrackerCleaner.clean].
class UrlCleanResult {
  const UrlCleanResult({
    required this.originalUrl,
    required this.cleanedUrl,
    required this.domain,
    this.removedParams = const [],
    this.rawPathCleaned = false,
    this.unwrappedRedirect = false,
    this.bypassedSigned = false,
  });

  final String originalUrl;
  final String cleanedUrl;
  final String domain;
  final List<RemovedParamInfo> removedParams;
  final bool rawPathCleaned;
  final bool unwrappedRedirect;
  final bool bypassedSigned;

  bool get hasChanges => !bypassedSigned && cleanedUrl != originalUrl;
  bool get hasUncertain => removedParams.any((p) => p.isUncertain);
}

class _CompiledProvider {
  _CompiledProvider({
    required this.name,
    required this.urlPattern,
    required this.hints,
    required this.exceptionsRaw,
    required this.redirectionsRaw,
    required this.rulesRaw,
    required this.referralRaw,
    required this.rawRulesRaw,
  });

  final String name;
  final RegExp urlPattern;

  /// Literal tokens extracted from the source `urlPattern`. A provider is only
  /// regex-tested when the URL contains at least one of them. Empty hints mean
  /// the provider is always considered (e.g. the global rules `.*` provider).
  final Set<String> hints;

  final List<dynamic> exceptionsRaw;
  final List<dynamic> redirectionsRaw;
  final List<dynamic> rulesRaw;
  final List<dynamic> referralRaw;
  final List<dynamic> rawRulesRaw;

  List<RegExp>? _exceptions;
  List<RegExp>? _redirections;
  List<RegExp>? _rules;
  List<RegExp>? _referral;
  List<RegExp>? _rawRules;

  // Sub-rules are compiled only when a provider actually matches a URL, so
  // startup no longer pays for all ~1,000 rule regexes up front.
  List<RegExp> get exceptions =>
      _exceptions ??= UrlTrackerCleaner._compileList(exceptionsRaw);
  List<RegExp> get redirections =>
      _redirections ??= UrlTrackerCleaner._compileList(redirectionsRaw);
  List<RegExp> get ruleParamPatterns =>
      _rules ??= UrlTrackerCleaner._compileAnchoredParams(rulesRaw);
  List<RegExp> get referralParamPatterns =>
      _referral ??= UrlTrackerCleaner._compileAnchoredParams(referralRaw);
  List<RegExp> get rawRules =>
      _rawRules ??= UrlTrackerCleaner._compileList(rawRulesRaw);
}

/// Intelligent URL tracker detector and cleaner powered by ClearURLs rules,
/// signed-URL guards, raw query preservation, and per-domain user overrides.
class UrlTrackerCleaner {
  UrlTrackerCleaner._();

  static final UrlTrackerCleaner instance = UrlTrackerCleaner._();

  static const String _assetPath = 'assets/rules/clearurls.min.json';

  static const Set<String> _signedParams = {
    'x-amz-signature',
    'x-amz-credential',
    'x-amz-security-token',
    'signature',
    'sig',
    'hmac',
    'expires',
    'googleaccessid',
    'token',
    'policy',
    'key-pair-id',
  };

  static const Set<String> _uncertainParams = {
    'ref',
    'ref_',
    'referrer',
    'source',
    'aff',
    'campaign',
    'share',
  };

  static final RegExp _wwwPrefixRegex = RegExp(r'^www\.');

  static const Set<String> _shortlinkHosts = {
    't.co',
    'bit.ly',
    'tinyurl.com',
    'amzn.to',
    'amzn.in',
    'ow.ly',
    'is.gd',
    'buff.ly',
    'rb.gy',
    'cutt.ly',
    'goo.gl',
    'shorturl.at',
  };

  static final List<RegExp> _fallbackTrackerPatterns = [
    RegExp(r'^utm_[a-z0-9_]+$', caseSensitive: false),
    RegExp(
      r'^(fbclid|gclid|dclid|msclkid|yclid|twclid|ttclid|li_fat_id)$',
      caseSensitive: false,
    ),
    RegExp(
      r'^(mc_cid|mc_eid|igshid|igsh|_hsenc|_hsmi|mkt_tok|vero_id|oly_enc_id|oly_anon_id|wickedid|srsltid)$',
      caseSensitive: false,
    ),
  ];

  final List<_CompiledProvider> _providers = [];
  bool _loaded = false;

  /// Loads ClearURLs rules from the bundled Flutter asset if not yet loaded.
  Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      final raw = await rootBundle.loadString(_assetPath);
      loadFromJsonString(raw);
    } catch (_) {
      _loaded = true;
    }
  }

  /// Parses ClearURLs JSON rules from [jsonStr].
  void loadFromJsonString(String jsonStr) {
    _providers.clear();
    final decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic>) {
      _loaded = true;
      return;
    }

    final providers = decoded['providers'];
    if (providers is! Map<String, dynamic>) {
      _loaded = true;
      return;
    }

    for (final entry in providers.entries) {
      final val = entry.value;
      if (val is! Map<String, dynamic>) continue;
      if (val['completeProvider'] == true) continue;

      final urlPattern = _safeRegex(val['urlPattern']);
      if (urlPattern == null) continue;

      _providers.add(
        _CompiledProvider(
          name: entry.key,
          urlPattern: urlPattern,
          hints: _extractHints(val['urlPattern'] as String? ?? ''),
          exceptionsRaw: _asList(val['exceptions']),
          redirectionsRaw: _asList(val['redirections']),
          rulesRaw: _asList(val['rules']),
          referralRaw: _asList(val['referralMarketing']),
          rawRulesRaw: _asList(val['rawRules']),
        ),
      );
    }
    _loaded = true;
  }

  static final RegExp _patternTokenRegex = RegExp(r'[a-z0-9][a-z0-9-]{2,}');
  static const Set<String> _nonSpecificTokens = {'http', 'https', 'www'};

  /// Extracts literal host-like tokens from a ClearURLs `urlPattern` so most
  /// providers can be skipped without running their regex for a given URL.
  static Set<String> _extractHints(String pattern) => _patternTokenRegex
      .allMatches(pattern.toLowerCase())
      .map((match) => match.group(0)!)
      .where((token) => !_nonSpecificTokens.contains(token))
      .toSet();

  static List<dynamic> _asList(dynamic value) =>
      value is List ? List<dynamic>.unmodifiable(value) : const <dynamic>[];

  /// Returns `true` if [rawUrl] uses a known URL shortener domain.
  bool isShortlink(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.host.isEmpty) return false;
    final host = uri.host.toLowerCase().replaceFirst(_wwwPrefixRegex, '');
    return _shortlinkHosts.contains(host);
  }

  /// Resolves a shortlink via HTTP `Location` headers without cookies or body download.
  Future<String?> resolveShortlink(String rawUrl) async {
    final trimmed = rawUrl.trim();
    final initial = Uri.tryParse(trimmed);
    if (initial == null) return null;

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 5)
      ..autoUncompress = false;

    try {
      final result = await NetworkTargetGuard.fetchFollowingPublicRedirects(
        client,
        initial,
        configureRequest: (req) {
          req.headers.set(HttpHeaders.userAgentHeader, 'Mozilla/5.0');
        },
      );
      await result.response?.drain<void>();
      final resolved = result.uri?.toString();
      if (resolved == null || resolved == trimmed) return null;
      return resolved;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Analyzes and cleans [rawUrl] using ClearURLs rules and optional [domainRules].
  UrlCleanResult clean(
    String rawUrl, {
    Map<String, Map<String, String>> domainRules = const {},
    bool ignoreUserRules = false,
  }) {
    final trimmed = rawUrl.trim();
    final initialUri = Uri.tryParse(trimmed);
    final initialDomain = initialUri?.host.toLowerCase() ?? '';

    if (trimmed.isEmpty || initialUri == null || !initialUri.hasScheme) {
      return UrlCleanResult(
        originalUrl: trimmed,
        cleanedUrl: trimmed,
        domain: initialDomain,
      );
    }

    // 1. Signed URL guard: never touch URLs with cryptographic signature parameters.
    if (_hasSignedParams(trimmed)) {
      return UrlCleanResult(
        originalUrl: trimmed,
        cleanedUrl: trimmed,
        domain: initialDomain,
        bypassedSigned: true,
      );
    }

    // 2. Looped redirect unwrapper (max depth 4).
    var working = trimmed;
    var unwrapped = false;
    for (var depth = 0; depth < 4; depth++) {
      final next = _unwrapSingleRedirect(working);
      if (next == null || next == working) break;
      working = next;
      unwrapped = true;
    }

    if (_hasSignedParams(working)) {
      return UrlCleanResult(
        originalUrl: trimmed,
        cleanedUrl: working,
        domain: Uri.tryParse(working)?.host.toLowerCase() ?? initialDomain,
        unwrappedRedirect: unwrapped,
        bypassedSigned: true,
      );
    }

    // 3. Split raw URL into base, raw query, and raw fragment without re-encoding.
    final parts = _splitRawUrl(working);
    final currentUri = Uri.tryParse(working);
    final domain = currentUri?.host.toLowerCase() ?? initialDomain;
    final userOverrides = ignoreUserRules
        ? const <String, String>{}
        : (domainRules[domain] ?? const <String, String>{});

    final matchingProviders = _matchingProvidersFor(working);
    final removed = <RemovedParamInfo>[];

    // 4. Clean raw query segments.
    final keptQuerySegments = _filterRawSegments(
      rawSegments: parts.querySegments,
      matchingProviders: matchingProviders,
      userOverrides: userOverrides,
      removedOut: removed,
    );

    // 5. Clean raw fragment if it looks like key=value pairs (and not #:~:text=).
    var keptFragment = parts.fragment;
    if (keptFragment != null &&
        keptFragment.contains('=') &&
        !keptFragment.startsWith(':~:')) {
      final fragSegments = keptFragment.split('&');
      final keptFragSegs = _filterRawSegments(
        rawSegments: fragSegments,
        matchingProviders: matchingProviders,
        userOverrides: userOverrides,
        removedOut: removed,
      );
      keptFragment = keptFragSegs.isEmpty ? null : keptFragSegs.join('&');
    }

    // 6. Apply ClearURLs rawRules (e.g. Amazon /ref=...) to base path.
    var basePath = parts.base;
    var rawPathCleaned = false;
    for (final provider in matchingProviders) {
      for (final rawRule in provider.rawRules) {
        final next = basePath.replaceAll(rawRule, '');
        if (next != basePath) {
          basePath = next;
          rawPathCleaned = true;
        }
      }
    }

    // Rebuild URL preserving exact original encoding of kept parts.
    final buf = StringBuffer(basePath);
    if (keptQuerySegments.isNotEmpty) {
      buf.write('?');
      buf.write(keptQuerySegments.join('&'));
    }
    if (keptFragment != null && keptFragment.isNotEmpty) {
      buf.write('#');
      buf.write(keptFragment);
    }

    return UrlCleanResult(
      originalUrl: trimmed,
      cleanedUrl: buf.toString(),
      domain: domain,
      removedParams: removed,
      rawPathCleaned: rawPathCleaned,
      unwrappedRedirect: unwrapped,
    );
  }

  List<_CompiledProvider> _matchingProvidersFor(String url) {
    final matches = <_CompiledProvider>[];
    final lowerUrl = url.toLowerCase();
    for (final p in _providers) {
      // Cheap literal pre-filter before running the provider's regex.
      if (p.hints.isNotEmpty && !p.hints.any(lowerUrl.contains)) continue;
      if (!p.urlPattern.hasMatch(url)) continue;
      if (p.exceptions.any((ex) => ex.hasMatch(url))) continue;
      matches.add(p);
    }
    return matches;
  }

  List<String> _filterRawSegments({
    required List<String> rawSegments,
    required List<_CompiledProvider> matchingProviders,
    required Map<String, String> userOverrides,
    required List<RemovedParamInfo> removedOut,
  }) {
    final kept = <String>[];
    for (final seg in rawSegments) {
      if (seg.isEmpty) continue;
      final eqIdx = seg.indexOf('=');
      final rawKey = eqIdx == -1 ? seg : seg.substring(0, eqIdx);
      String decodedKey;
      try {
        decodedKey = Uri.decodeComponent(rawKey);
      } catch (_) {
        decodedKey = rawKey;
      }
      final keyLower = decodedKey.toLowerCase();

      // Per-domain user rule takes highest precedence.
      final override = userOverrides[keyLower];
      if (override == DbConstants.paramActionKeep) {
        kept.add(seg);
        continue;
      }
      if (override == DbConstants.paramActionStrip) {
        removedOut.add(
          RemovedParamInfo(
            name: decodedKey,
            rawSegment: seg,
            isUncertain: _uncertainParams.contains(keyLower),
            sourceLabel: 'Saved rule',
          ),
        );
        continue;
      }

      // Check ClearURLs rules + fallback trackers.
      String? matchedSource;
      var isUncertain = _uncertainParams.contains(keyLower);

      for (final pattern in _fallbackTrackerPatterns) {
        if (pattern.hasMatch(decodedKey)) {
          matchedSource = 'Tracker';
          break;
        }
      }

      if (matchedSource == null) {
        for (final provider in matchingProviders) {
          if (provider.ruleParamPatterns.any((r) => r.hasMatch(decodedKey))) {
            matchedSource = provider.name;
            break;
          }
          if (provider.referralParamPatterns.any(
            (r) => r.hasMatch(decodedKey),
          )) {
            matchedSource = '${provider.name} (referral)';
            isUncertain = true;
            break;
          }
        }
      }

      if (matchedSource == null && isUncertain) {
        matchedSource = 'Possible tracker';
      }

      if (matchedSource != null) {
        removedOut.add(
          RemovedParamInfo(
            name: decodedKey,
            rawSegment: seg,
            isUncertain: isUncertain,
            sourceLabel: matchedSource,
          ),
        );
      } else {
        kept.add(seg);
      }
    }
    return kept;
  }

  String? _unwrapSingleRedirect(String url) {
    for (final p in _matchingProvidersFor(url)) {
      for (final redir in p.redirections) {
        final match = redir.firstMatch(url);
        if (match != null && match.groupCount >= 1) {
          final target = match.group(1);
          if (target != null && target.isNotEmpty) {
            try {
              final decoded = Uri.decodeComponent(target);
              if (decoded.startsWith('http://') ||
                  decoded.startsWith('https://')) {
                return decoded;
              }
            } catch (_) {
              // Ignore malformed percent encoding.
            }
          }
        }
      }
    }
    return null;
  }

  bool _hasSignedParams(String url) {
    final parts = _splitRawUrl(url);
    for (final seg in parts.querySegments) {
      final eqIdx = seg.indexOf('=');
      final key = (eqIdx == -1 ? seg : seg.substring(0, eqIdx)).toLowerCase();
      if (_signedParams.contains(key)) return true;
    }
    return false;
  }

  _RawUrlParts _splitRawUrl(String url) {
    final hashIdx = url.indexOf('#');
    final beforeHash = hashIdx == -1 ? url : url.substring(0, hashIdx);
    final fragment = hashIdx == -1 ? null : url.substring(hashIdx + 1);

    final qIdx = beforeHash.indexOf('?');
    if (qIdx == -1) {
      return _RawUrlParts(
        base: beforeHash,
        querySegments: const [],
        fragment: fragment,
      );
    }
    final base = beforeHash.substring(0, qIdx);
    final query = beforeHash.substring(qIdx + 1);
    return _RawUrlParts(
      base: base,
      querySegments: query.isEmpty ? const [] : query.split('&'),
      fragment: fragment,
    );
  }

  static RegExp? _safeRegex(dynamic raw) {
    if (raw is! String || raw.isEmpty) return null;
    try {
      return RegExp(raw, caseSensitive: false);
    } catch (_) {
      return null;
    }
  }

  static List<RegExp> _compileList(dynamic list) {
    if (list is! List) return const [];
    final out = <RegExp>[];
    for (final item in list) {
      final r = _safeRegex(item);
      if (r != null) out.add(r);
    }
    return out;
  }

  static List<RegExp> _compileAnchoredParams(dynamic list) {
    if (list is! List) return const [];
    final out = <RegExp>[];
    for (final item in list) {
      if (item is! String || item.isEmpty) continue;
      final r = _safeRegex('^(?:$item)\$');
      if (r != null) out.add(r);
    }
    return out;
  }
}

class _RawUrlParts {
  const _RawUrlParts({
    required this.base,
    required this.querySegments,
    this.fragment,
  });

  final String base;
  final List<String> querySegments;
  final String? fragment;
}
