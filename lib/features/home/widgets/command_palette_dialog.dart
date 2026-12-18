import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/models/collection_model.dart';
import '../../../data/models/tag_model.dart';
import '../../../data/models/weblink.dart';
import '../state/notice_messages.dart';
import 'palette_shell.dart';

enum CommandMatchType { category, collection, tag, weblink }

/// Result chosen from [CommandPaletteDialog].
class CommandPaletteSelection {
  const CommandPaletteSelection({
    required this.type,
    this.category,
    this.collectionId,
    this.tagId,
    this.weblink,
  });

  final CommandMatchType type;
  final String? category;
  final int? collectionId;
  final int? tagId;
  final Weblink? weblink;
}

/// Instant Ctrl+K command palette searching across categories, collections,
/// tags, and saved weblinks.
class CommandPaletteDialog extends StatefulWidget {
  const CommandPaletteDialog({
    super.key,
    required this.collections,
    required this.tags,
    required this.onSearchWeblinks,
  });

  final List<CollectionModel> collections;
  final List<TagModel> tags;
  final Future<List<Weblink>> Function(String query) onSearchWeblinks;

  @override
  State<CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<CommandPaletteDialog> {
  final TextEditingController _queryCtrl = TextEditingController();
  List<Weblink> _matchingLinks = [];
  bool _loadingLinks = false;
  Timer? _searchDebounce;
  int _searchSequence = 0;

  @override
  void initState() {
    super.initState();
    _runLinkSearch('');
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _queryCtrl.dispose();
    super.dispose();
  }

  Future<void> _runLinkSearch(String query) async {
    final sequence = ++_searchSequence;
    setState(() => _loadingLinks = true);
    final results = await widget.onSearchWeblinks(query);
    // Ignore a stale response that finished after a newer query.
    if (!mounted || sequence != _searchSequence) return;
    setState(() {
      _matchingLinks = results.take(15).toList();
      _loadingLinks = false;
    });
  }

  void _scheduleLinkSearch(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: 150),
      () => _runLinkSearch(query),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _queryCtrl.text.trim().toLowerCase();

    final items = <PaletteItem<CommandPaletteSelection>>[
      for (final cat in AppConstants.categories)
        if (q.isEmpty ||
            AppConstants.labelForCategory(cat).toLowerCase().contains(q))
          PaletteItem(
            icon: PhosphorIconsDuotone.squaresFour,
            title: AppConstants.labelForCategory(cat),
            subtitle: 'Category',
            value: CommandPaletteSelection(
              type: CommandMatchType.category,
              category: cat,
            ),
          ),
      for (final c in widget.collections)
        if (q.isEmpty || c.title.toLowerCase().contains(q))
          PaletteItem(
            icon: PhosphorIconsDuotone.folderSimple,
            title: c.title,
            subtitle: 'Collection · ${plural(c.itemCount, 'link')}',
            value: CommandPaletteSelection(
              type: CommandMatchType.collection,
              collectionId: c.id,
            ),
          ),
      for (final t in widget.tags)
        if (q.isEmpty || t.name.toLowerCase().contains(q))
          PaletteItem(
            icon: PhosphorIconsDuotone.tag,
            title: '#${t.name}',
            subtitle: 'Tag · ${plural(t.itemCount, 'item')}',
            value: CommandPaletteSelection(
              type: CommandMatchType.tag,
              tagId: t.id,
            ),
          ),
      for (final w in _matchingLinks)
        PaletteItem(
          icon: PhosphorIconsDuotone.link,
          title: w.title,
          subtitle: w.domain ?? w.url,
          value: CommandPaletteSelection(
            type: CommandMatchType.weblink,
            weblink: w,
          ),
        ),
    ].take(40).toList();

    return PaletteShell<CommandPaletteSelection>(
      controller: _queryCtrl,
      hintText: 'Jump to link, collection, tag, or category...',
      emptyText: 'No matching items.',
      loading: _loadingLinks,
      items: items,
      onChanged: (v) {
        // Local category/collection/tag filtering is instant; only the DB
        // lookup is debounced and guarded against out-of-order responses.
        setState(() {});
        _scheduleLinkSearch(v);
      },
      onSelect: (selection) => Navigator.pop(context, selection),
    );
  }
}
