import 'dart:async';
import 'dart:io' show HttpClient;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/url_metadata_fetcher.dart';
import '../../../data/models/collection_model.dart';
import '../../../data/models/tag_model.dart';
import '../../../data/repositories/link_repository.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../state/notice_messages.dart';
import '../state/taxonomy_selection.dart';
import 'side_inspector_pane.dart';
import 'weblink_taxonomy_sections.dart';

/// Result returned when saving [BulkAddPane].
class BulkAddResult {
  const BulkAddResult({
    required this.items,
    required this.category,
    this.inQueue = false,
    required this.collectionIds,
    required this.tagNames,
    required this.skippedDuplicates,
    this.failedFetchUrls = const [],
  });

  final List<BulkWeblinkInput> items;
  final String category;
  final bool inQueue;
  final List<int> collectionIds;
  final List<String> tagNames;
  final int skippedDuplicates;
  final List<String> failedFetchUrls;
}

/// Right-hand pane for pasting multiple URLs at once, skipping duplicates,
/// and assigning shared category, collections, and tags.
class BulkAddPane extends StatefulWidget {
  const BulkAddPane({
    super.key,
    this.initialText,
    required this.existingNormalizedUrls,
    this.initialCategory,
    this.initialCollectionId,
    required this.collections,
    required this.tags,
    required this.onSave,
    this.onCreateCollection,
    required this.onClose,
  });

  final String? initialText;
  final Set<String> existingNormalizedUrls;
  final String? initialCategory;
  final int? initialCollectionId;
  final List<CollectionModel> collections;
  final List<TagModel> tags;
  final ValueChanged<BulkAddResult> onSave;
  final Future<int?> Function(String title)? onCreateCollection;
  final VoidCallback onClose;

  @override
  State<BulkAddPane> createState() => _BulkAddPaneState();
}

class _BulkAddPaneState extends State<BulkAddPane> {
  late final TextEditingController _urlsCtrl;
  final TextEditingController _collectionFilterCtrl = TextEditingController();
  final TextEditingController _newTagCtrl = TextEditingController();

  late String _category;
  bool _inQueue = false;
  late Set<int> _selectedCollections;
  late Set<String> _selectedTags;
  late List<String> _availableTagNames;

  List<String> _newUrls = [];
  int _duplicateCount = 0;
  bool _saving = false;
  final ValueNotifier<int> _fetchedDone = ValueNotifier<int>(0);
  Timer? _reparseDebounce;

  @override
  void initState() {
    super.initState();
    _urlsCtrl = TextEditingController(text: widget.initialText ?? '');
    _category = widget.initialCategory ?? AppConstants.defaultCategory;
    _selectedCollections = {
      if (widget.initialCollectionId != null) widget.initialCollectionId!,
    };
    _selectedTags = {};
    _availableTagNames = widget.tags.map((t) => t.name).toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    _reparseUrls();
  }

  @override
  void dispose() {
    _reparseDebounce?.cancel();
    _fetchedDone.dispose();
    _urlsCtrl.dispose();
    _collectionFilterCtrl.dispose();
    _newTagCtrl.dispose();
    super.dispose();
  }

  void _reparseUrls() {
    final extracted = UrlMetadataFetcher.extractUrls(
      _urlsCtrl.text,
      deduplicate: false,
    );
    final fresh = <String>[];
    final seenInBatch = <String>{};
    var dupes = 0;
    for (final u in extracted) {
      final key = UrlMetadataFetcher.normalizeUrlKey(u);
      if (widget.existingNormalizedUrls.contains(key) ||
          !seenInBatch.add(key)) {
        dupes++;
      } else {
        fresh.add(u);
      }
    }
    setState(() {
      _newUrls = fresh;
      _duplicateCount = dupes;
    });
  }

  /// Debounced entry point used while the user is typing.
  void _scheduleReparse() {
    _reparseDebounce?.cancel();
    _reparseDebounce = Timer(const Duration(milliseconds: 200), _reparseUrls);
  }

  void _addCustomTag() {
    final added = TaxonomySelection.addCustomTag(
      _newTagCtrl.text,
      availableTagNames: _availableTagNames,
      selectedTags: _selectedTags,
    );
    if (!added) return;
    setState(() => _newTagCtrl.clear());
  }

  Future<void> _submit() async {
    if (_newUrls.isEmpty || _saving) return;

    setState(() => _saving = true);
    _fetchedDone.value = 0;

    final results = List<BulkWeblinkInput?>.filled(_newUrls.length, null);
    final failedFetchUrls = <String>[];

    const concurrency = 4;
    var cursor = 0;
    // One client for all workers keeps TCP/TLS connections alive between URLs.
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);

    Future<void> worker() async {
      while (true) {
        final index = cursor++;
        if (index >= _newUrls.length) break;
        final url = _newUrls[index];
        final meta = await UrlMetadataFetcher.fetchWithClient(url, client);
        if (meta == null) {
          failedFetchUrls.add(url);
        }
        final fallbackTitle = UrlMetadataFetcher.extractDomain(url) ?? url;
        results[index] = BulkWeblinkInput(
          url: url,
          title: (meta?.title != null && meta!.title!.trim().isNotEmpty)
              ? meta.title!.trim()
              : fallbackTitle,
          description: meta?.description,
        );
        _fetchedDone.value++;
      }
    }

    try {
      await Future.wait(
        List.generate(
          _newUrls.length < concurrency ? _newUrls.length : concurrency,
          (_) => worker(),
        ),
      );
    } finally {
      client.close(force: true);
    }

    if (!mounted) return;
    widget.onSave(
      BulkAddResult(
        items: results.whereType<BulkWeblinkInput>().toList(),
        category: _category,
        inQueue: _inQueue,
        collectionIds: _selectedCollections.toList(),
        tagNames: _selectedTags.toList(),
        skippedDuplicates: _duplicateCount,
        failedFetchUrls: failedFetchUrls,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SideInspectorPane(
      title: 'Bulk Add Links',
      onClose: _saving ? null : widget.onClose,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextArea(
            controller: _urlsCtrl,
            autofocus: widget.initialText == null,
            maxLines: 8,
            onChanged: (_) => _scheduleReparse(),
            decoration: const InputDecoration(
              hintText: 'Paste URLs (one per line or space-separated)\nhttps://example.com\nhttps://flutter.dev',
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${plural(_newUrls.length, 'new link')} ready'
            '${_duplicateCount > 0 ? ' · ${plural(_duplicateCount, 'duplicate')} skipped' : ''}',
            style: AppTypography.caption.copyWith(
              color: _newUrls.isNotEmpty
                  ? AppColors.success
                  : AppColors.neutral10,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          CategoryChoiceSection(
            selectedCategory: _category,
            enabled: !_saving,
            onCategoryChanged: (v) => setState(() => _category = v),
          ),
          const SizedBox(height: AppSpacing.xxl),
          AppSwitchTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            hoverColor: Colors.transparent,
            controlAffinity: ListTileControlAffinity.trailing,
            title: Text(
              'Add to Reading Queue',
              style: AppTypography.subtitle.copyWith(
                color: AppColors.neutral12.withValues(alpha: 0.85),
                fontWeight: FontWeight.w600,
              ),
            ),
            value: _inQueue,
            onChanged: _saving ? null : (v) => setState(() => _inQueue = v),
          ),
          const SizedBox(height: AppSpacing.xl),
          CollectionPickerSection(
            filterController: _collectionFilterCtrl,
            collections: widget.collections,
            selectedCollectionIds: _selectedCollections,
            enabled: !_saving,
            onFilterChanged: () => setState(() {}),
            onAddCollection: widget.onCreateCollection == null
                ? null
                : () async {
                    final id = await TaxonomySelection.addOrSelectCollection(
                      rawTitle: _collectionFilterCtrl.text,
                      collections: widget.collections,
                      selectedCollectionIds: _selectedCollections,
                      createCollection: widget.onCreateCollection!,
                    );
                    if (!mounted || id == null) return;
                    setState(() => _collectionFilterCtrl.clear());
                  },
            onToggleCollection: (cId, selected) {
              setState(
                () => TaxonomySelection.toggleSetItem(
                  _selectedCollections,
                  cId,
                  selected,
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          TagPickerSection(
            newTagController: _newTagCtrl,
            availableTagNames: _availableTagNames,
            selectedTags: _selectedTags,
            enabled: !_saving,
            onAddCustomTag: _addCustomTag,
            onToggleTag: (tag, selected) {
              setState(
                () => TaxonomySelection.toggleSetItem(
                  _selectedTags,
                  tag,
                  selected,
                ),
              );
            },
          ),
          if (_saving) ...[
            const SizedBox(height: AppSpacing.md),
            ValueListenableBuilder<int>(
              valueListenable: _fetchedDone,
              builder: (context, done, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LinearProgressIndicator(
                    value: _newUrls.isEmpty ? null : done / _newUrls.length,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Fetching metadata: $done / ${_newUrls.length}...',
                    style: AppTypography.tagline.copyWith(
                      color: AppColors.neutral10,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      footer: Row(
        children: [
          AppButton.text(
            size: AppButtonSize.large,
            textColor: AppColors.neutral11,
            onPressed: _saving ? null : widget.onClose,
            child: const Text('Cancel'),
          ),
          const Spacer(),
          AppButton(
            size: AppButtonSize.large,
            loading: _saving,
            onPressed: (_newUrls.isEmpty || _saving) ? null : _submit,
            child: Text(
              _saving ? 'Saving...' : 'Save ${_newUrls.length} Links',
            ),
          ),
        ],
      ),
    );
  }
}
