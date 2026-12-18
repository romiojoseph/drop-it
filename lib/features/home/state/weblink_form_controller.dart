import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/url_metadata_fetcher.dart';
import '../../../core/utils/url_tracker_cleaner.dart';
import '../../../data/models/collection_model.dart';
import '../../../data/models/tag_model.dart';
import '../../../data/models/weblink.dart';
import 'taxonomy_selection.dart';

/// Result returned when saving a weblink form.
class WeblinkFormResult {
  const WeblinkFormResult({
    required this.title,
    required this.url,
    this.description,
    this.notes,
    required this.category,
    this.inQueue = false,
    required this.collectionIds,
    required this.tagNames,
  });

  final String title;
  final String url;
  final String? description;
  final String? notes;
  final String category;
  final bool inQueue;
  final List<int> collectionIds;
  final List<String> tagNames;
}

/// Unified form state machine shared by [WeblinkEditorDialog] and [WeblinkInspectorPane].
class WeblinkFormController extends ChangeNotifier {
  WeblinkFormController({
    this.debounceDuration = const Duration(milliseconds: 450),
    this.fallbackFetchError =
        'Could not fetch page metadata (you can fill it manually).',
    this.onCreateCollection,
    this.metadataFetcher,
    this.shortlinkResolver,
  });

  final Duration debounceDuration;
  final String fallbackFetchError;
  final Future<int?> Function(String title)? onCreateCollection;
  final Future<UrlMetadata?> Function(String url)? metadataFetcher;
  final Future<String?> Function(String url)? shortlinkResolver;

  final TextEditingController urlCtrl = TextEditingController();
  final TextEditingController titleCtrl = TextEditingController();
  final TextEditingController descCtrl = TextEditingController();
  final TextEditingController notesCtrl = TextEditingController();
  final TextEditingController collectionFilterCtrl = TextEditingController();
  final TextEditingController newTagCtrl = TextEditingController();

  String category = AppConstants.defaultCategory;
  bool inQueue = false;
  Set<int> selectedCollections = {};
  Set<String> selectedTags = {};
  List<String> availableTagNames = [];
  List<CollectionModel> collections = const [];

  bool fetchingMeta = false;
  bool resolvingShortlink = false;
  bool saving = false;
  String? fetchStatus;
  String? urlError;

  /// Per-domain tracker preferences, used when cleaning/resolving the URL.
  Map<String, Map<String, String>> domainRules = const {};

  String _lastFetchedUrl = '';
  Timer? _debounce;
  bool _disposed = false;

  String _analyzedUrl = '';
  UrlCleanResult? _cachedClean;
  bool _cachedShortlink = false;
  String _lastAnalysisSignature = '';

  bool get canCreateCollection => onCreateCollection != null;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Updates the per-domain tracker rules and invalidates cached URL analysis.
  void updateDomainRules(Map<String, Map<String, String>> rules) {
    if (identical(rules, domainRules)) return;
    domainRules = rules;
    _cachedClean = null;
    _notify();
  }

  void _ensureUrlAnalysis() {
    final url = urlCtrl.text;
    if (_cachedClean != null && url == _analyzedUrl) return;
    _analyzedUrl = url;
    _cachedClean = UrlTrackerCleaner.instance.clean(
      url,
      domainRules: domainRules,
    );
    _cachedShortlink = UrlTrackerCleaner.instance.isShortlink(url);
  }

  /// Whether the current URL uses a known shortener. Cached per URL string.
  bool get isShortlink {
    _ensureUrlAnalysis();
    return _cachedShortlink;
  }

  /// Cleaning result for the current URL. Cached per URL string so rebuilding
  /// the form on unrelated changes never re-runs the ClearURLs engine.
  UrlCleanResult get cleanCheck {
    _ensureUrlAnalysis();
    return _cachedClean!;
  }

  /// Loads initial form state from an existing [weblink] or prefill values.
  void loadFromWeblink(
    Weblink? weblink, {
    String? initialUrl,
    String? initialTitle,
    String? initialDescription,
    String? initialCategory,
    int? initialCollectionId,
    required List<CollectionModel> collections,
    required List<TagModel> tags,
    bool markExtensionFilled = false,
  }) {
    _debounce?.cancel();
    final startUrl = weblink?.url ?? initialUrl ?? '';
    urlCtrl.text = startUrl;
    titleCtrl.text = weblink?.title ?? initialTitle ?? '';
    descCtrl.text = weblink?.description ?? initialDescription ?? '';
    notesCtrl.text = weblink?.notes ?? '';
    category =
        weblink?.category ?? initialCategory ?? AppConstants.defaultCategory;
    inQueue = weblink?.inQueue ?? false;
    selectedCollections = {
      ...?weblink?.collectionIds,
      if (weblink == null && initialCollectionId != null) initialCollectionId,
    };
    selectedTags = {...?weblink?.tags};
    this.collections = collections;
    _lastFetchedUrl = weblink?.url ?? '';
    fetchStatus = null;
    urlError = null;

    if (markExtensionFilled && weblink == null && initialTitle != null) {
      _lastFetchedUrl = startUrl;
      fetchStatus = 'Filled from browser extension.';
    }

    syncTaxonomy(collections: collections, tags: tags);
  }

  /// Refreshes available collections and tag names without resetting user edits.
  void syncTaxonomy({
    required List<CollectionModel> collections,
    required List<TagModel> tags,
  }) {
    this.collections = collections;
    availableTagNames = {...tags.map((t) => t.name), ...selectedTags}.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    _notify();
  }

  void onUrlChanged(String value) {
    _debounce?.cancel();

    // Recompute the (cached) URL analysis once per text change and only notify
    // listeners when something they render actually changed.
    _ensureUrlAnalysis();
    final clean = _cachedClean!;
    final signature =
        '${clean.hasChanges}|${clean.removedParams.length}|$_cachedShortlink';
    final analysisChanged = signature != _lastAnalysisSignature;
    _lastAnalysisSignature = signature;
    final hadError = urlError != null;
    if (hadError) urlError = null;
    if (analysisChanged || hadError) _notify();

    final normalized = UrlMetadataFetcher.normalizeUrl(value);
    if (normalized == _lastFetchedUrl ||
        (!normalized.startsWith('http://') &&
            !normalized.startsWith('https://'))) {
      return;
    }
    _debounce = Timer(debounceDuration, () {
      fetchMetadata(overwrite: false);
    });
  }

  Future<void> fetchMetadata({required bool overwrite}) async {
    final normalized = UrlMetadataFetcher.normalizeUrl(urlCtrl.text);
    if (normalized.isEmpty) return;

    fetchingMeta = true;
    fetchStatus = null;
    _notify();

    _lastFetchedUrl = normalized;
    final meta = await (metadataFetcher ?? UrlMetadataFetcher.fetch)(
      normalized,
    );
    if (_disposed) return;

    fetchingMeta = false;
    if (meta == null || !meta.hasData) {
      fetchStatus = meta?.errorReason ?? fallbackFetchError;
      _notify();
      return;
    }
    if (meta.title != null && (overwrite || titleCtrl.text.trim().isEmpty)) {
      titleCtrl.text = meta.title!;
    }
    if (meta.description != null &&
        (overwrite || descCtrl.text.trim().isEmpty)) {
      descCtrl.text = meta.description!;
    }
    fetchStatus = 'Fetched metadata from page.';
    _notify();
  }

  Future<void> resolveShortlink() async {
    resolvingShortlink = true;
    fetchStatus = null;
    _notify();

    final resolved =
        await (shortlinkResolver ??
            UrlTrackerCleaner.instance.resolveShortlink)(urlCtrl.text);
    if (_disposed) return;

    resolvingShortlink = false;
    if (resolved != null) {
      urlCtrl.text = UrlTrackerCleaner.instance
          .clean(resolved, domainRules: domainRules)
          .cleanedUrl;
      fetchStatus = 'Resolved shortlink destination.';
    } else {
      fetchStatus = 'Could not resolve shortlink.';
    }
    _notify();
  }

  void cleanTrackers() {
    final cleaned = cleanCheck;
    if (!cleaned.hasChanges) return;
    urlCtrl.text = cleaned.cleanedUrl;
    fetchStatus = 'Trackers trimmed from URL.';
    _notify();
  }

  void setCategory(String value) {
    category = value;
    _notify();
  }

  void setInQueue(bool value) {
    inQueue = value;
    _notify();
  }

  void notifyFilterChanged() {
    _notify();
  }

  void toggleCollection(int collectionId, bool selected) {
    TaxonomySelection.toggleSetItem(
      selectedCollections,
      collectionId,
      selected,
    );
    _notify();
  }

  Future<void> addOrSelectCollection() async {
    final creator = onCreateCollection;
    if (creator == null) return;
    final id = await TaxonomySelection.addOrSelectCollection(
      rawTitle: collectionFilterCtrl.text,
      collections: collections,
      selectedCollectionIds: selectedCollections,
      createCollection: creator,
    );
    if (_disposed || id == null) return;
    collectionFilterCtrl.clear();
    _notify();
  }

  void addCustomTag() {
    final added = TaxonomySelection.addCustomTag(
      newTagCtrl.text,
      availableTagNames: availableTagNames,
      selectedTags: selectedTags,
    );
    if (!added) return;
    newTagCtrl.clear();
    _notify();
  }

  void toggleTag(String tag, bool selected) {
    TaxonomySelection.toggleSetItem(selectedTags, tag, selected);
    _notify();
  }

  /// Validates the URL and builds a [WeblinkFormResult], or sets [urlError]
  /// and returns `null` when invalid.
  WeblinkFormResult? buildResult() {
    if (UrlMetadataFetcher.tryParseWebUrl(urlCtrl.text) == null) {
      urlError = 'Enter a valid HTTP(S) URL.';
      _notify();
      return null;
    }

    final url = UrlMetadataFetcher.normalizeUrl(urlCtrl.text);
    if (urlError != null) {
      urlError = null;
      _notify();
    }

    var title = titleCtrl.text.trim();
    if (title.isEmpty) {
      title = UrlMetadataFetcher.extractDomain(url) ?? url;
    }

    return WeblinkFormResult(
      title: title,
      url: url,
      description: descCtrl.text,
      notes: notesCtrl.text,
      category: category,
      inQueue: inQueue,
      collectionIds: selectedCollections.toList(),
      tagNames: selectedTags.toList(),
    );
  }

  /// Validates and submits via [onSave], tracking [saving] state.
  Future<bool> submitWith(
    Future<void> Function(WeblinkFormResult result) onSave,
  ) async {
    final result = buildResult();
    if (result == null || saving) return false;
    saving = true;
    _notify();
    try {
      await onSave(result);
      return true;
    } finally {
      saving = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    urlCtrl.dispose();
    titleCtrl.dispose();
    descCtrl.dispose();
    notesCtrl.dispose();
    collectionFilterCtrl.dispose();
    newTagCtrl.dispose();
    super.dispose();
  }
}
