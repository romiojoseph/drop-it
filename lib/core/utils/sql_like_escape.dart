/// Builds a LIKE pattern that matches [term] literally.
///
/// `!` is used as the escape character: `!` itself becomes `!!`, and the two
/// SQLite wildcards become `!%` and `!_`. The caller must add `ESCAPE '!'`.
String buildLikeSearchPattern(String term) {
  final escaped = term
      .replaceAll('!', '!!')
      .replaceAll('%', '!%')
      .replaceAll('_', '!_');
  return '%$escaped%';
}
