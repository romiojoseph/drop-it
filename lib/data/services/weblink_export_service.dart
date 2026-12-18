import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/utils/csv_utils.dart';
import '../../core/utils/url_tracker_cleaner.dart';
import '../models/collection_model.dart';
import '../models/weblink.dart';

enum ExportFormat {
  csv('CSV (.csv)', 'csv'),
  json('JSON (.json)', 'json');

  const ExportFormat(this.label, this.extension);

  final String label;
  final String extension;
}

/// Exports a list of [Weblink]s to CSV or JSON.
class WeblinkExporter {
  WeblinkExporter._();

  static final RegExp _unsafeFilenameChars = RegExp(r'[^a-z0-9]+');
  static final RegExp _edgeUnderscores = RegExp(r'^_+|_+$');

  /// Exports [weblinks] to the user's Downloads directory and returns the saved file path.
  static Future<String> export({
    required List<Weblink> weblinks,
    required ExportFormat format,
    required Map<int, CollectionModel> collectionsById,
    required String viewLabel,
    required bool trimTrackers,
    Map<String, Map<String, String>> domainRules = const {},
  }) async {
    final dir =
        await getDownloadsDirectory() ??
        await getApplicationDocumentsDirectory();
    final safeView = viewLabel
        .toLowerCase()
        .replaceAll(_unsafeFilenameChars, '_')
        .replaceAll(_edgeUnderscores, '');
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final fileName =
        'dropit_${safeView.isEmpty ? 'links' : safeView}_$stamp.${format.extension}';
    final filePath = p.join(dir.path, fileName);

    String resolveUrl(String rawUrl) {
      if (!trimTrackers) return rawUrl;
      return UrlTrackerCleaner.instance
          .clean(rawUrl, domainRules: domainRules)
          .cleanedUrl;
    }

    final content = switch (format) {
      ExportFormat.csv => _toCsv(weblinks, collectionsById, resolveUrl),
      ExportFormat.json => _toJson(weblinks, collectionsById, resolveUrl),
    };

    await File(filePath).writeAsString(content, encoding: utf8);
    return filePath;
  }

  static String _toCsv(
    List<Weblink> weblinks,
    Map<int, CollectionModel> collectionsById,
    String Function(String) resolveUrl,
  ) {
    final buf = StringBuffer();
    buf.writeln('title,description,url,domain,collections,tags');
    for (final w in weblinks) {
      final cols = w.collectionIds
          .map((id) => collectionsById[id]?.title)
          .whereType<String>()
          .join('; ');
      final tags = w.tags.join('; ');
      buf.writeln(
        [
          csvCell(w.title),
          csvCell(w.description ?? ''),
          csvCell(resolveUrl(w.url)),
          csvCell(w.domain ?? ''),
          csvCell(cols),
          csvCell(tags),
        ].join(','),
      );
    }
    return buf.toString();
  }

  static String _toJson(
    List<Weblink> weblinks,
    Map<int, CollectionModel> collectionsById,
    String Function(String) resolveUrl,
  ) {
    final list = weblinks.map((w) {
      final cols = w.collectionIds
          .map((id) => collectionsById[id]?.title)
          .whereType<String>()
          .toList();
      return {
        'title': w.title,
        'description': w.description,
        'url': resolveUrl(w.url),
        'domain': w.domain,
        'collections': cols,
        'tags': w.tags,
      };
    }).toList();
    return const JsonEncoder.withIndent('  ').convert(list);
  }
}
