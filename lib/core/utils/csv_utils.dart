/// Escapes and quotes a single CSV cell value according to RFC 4180.
String csvCell(String value) {
  final escaped = value.replaceAll('"', '""');
  return '"$escaped"';
}
