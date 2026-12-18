/// Domain normalization, alias resolution, and variant expansion helpers.
class DomainUtils {
  DomainUtils._();

  static const List<String> _stripPrefixes = ['www.', 'm.', 'mobile.'];

  /// Lowercases [rawDomain] and strips `www.`, `m.`, and `mobile.` prefixes.
  static String stripSubdomainPrefix(String rawDomain) {
    var d = rawDomain.trim().toLowerCase();
    for (final prefix in _stripPrefixes) {
      if (d.startsWith(prefix) && d.length > prefix.length) {
        d = d.substring(prefix.length);
        break;
      }
    }
    return d;
  }

  /// Resolves [rawDomain] to its canonical form using [aliases].
  static String canonicalize(
    String rawDomain,
    Map<String, String> aliases,
  ) {
    var current = stripSubdomainPrefix(rawDomain);
    final seen = <String>{current};
    for (var hop = 0; hop < 3; hop++) {
      final mapped = aliases[current];
      if (mapped == null || mapped.isEmpty) break;
      final next = stripSubdomainPrefix(mapped);
      if (!seen.add(next)) break;
      current = next;
    }
    return current;
  }

  /// Expands a canonical [domain] into all matching raw host variants
  /// (including `www.`, `m.`, `mobile.` prefixes and any aliases pointing to it).
  static Set<String> expandVariants(
    String domain,
    Map<String, String> aliases,
  ) {
    final canonical = canonicalize(domain, aliases);
    final roots = <String>{canonical};

    for (final entry in aliases.entries) {
      if (canonicalize(entry.value, aliases) == canonical) {
        roots.add(stripSubdomainPrefix(entry.key));
      }
    }

    final variants = <String>{};
    for (final root in roots) {
      variants.add(root);
      for (final prefix in _stripPrefixes) {
        variants.add('$prefix$root');
      }
    }
    return variants;
  }
}
