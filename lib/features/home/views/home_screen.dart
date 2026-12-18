import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/url_tracker_cleaner.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/local/app_database.dart';
import '../../../data/models/collection_model.dart';
import '../../../data/models/domain_group.dart';
import '../../../data/models/incoming_link_payload.dart';
import '../../../data/models/tag_model.dart';
import '../../../data/models/trash_item.dart';
import '../../../data/models/weblink.dart';
import '../../../data/repositories/link_repository.dart';
import '../../../data/services/local_bridge_server.dart';
import '../state/notice_messages.dart';
import '../state/selection_actions.dart';
import '../state/sidebar_selection_label.dart';
import '../state/weblink_actions.dart';
import '../widgets/bulk_add_pane.dart';
import '../widgets/sidebar_nav.dart';
import '../widgets/weblink_inspector_pane.dart';
import '../widgets/window_title_bar.dart';
import 'home_screen_body.dart';
import 'home_screen_crud.dart';
import 'home_screen_dialogs.dart';
import 'home_screen_toolbar.dart';
import 'home_screen_url_actions.dart';
import 'selection_bars.dart';

/// Main workspace shell coordinating sidebar navigation, search, shortcuts,
/// side-pane inspector, bulk actions, and CRUD views.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.repository,
    this.startBridge = true,
    this.initialIncomingLink,
  });

  /// Optional pre-built repository. When supplied, no on-disk database is
  /// opened — used by hermetic widget tests.
  final LinkRepository? repository;
  final bool startBridge;
  final IncomingLinkPayload? initialIncomingLink;

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  LinkRepository? repository;
  final LocalBridgeServer bridgeServer = LocalBridgeServer();
  bool loading = true;
  String? error;

  SidebarSelection selection = const SidebarSelection(mode: NavMode.allLinks);
  WeblinkSort sort = WeblinkSort.newest;
  final TextEditingController searchCtrl = TextEditingController();
  Timer? searchDebounce;

  List<Weblink> webLinks = [];
  List<CollectionModel> collections = [];
  List<DomainGroup> domainGroups = [];
  List<TagModel> tags = [];
  List<TrashItem> trash = [];
  int trashCount = 0;
  Map<String, int> categoryCounts = {};
  Map<String, Map<String, String>> domainParamRules = {};
  int totalLinksCount = 0;
  int starredCount = 0;
  int queueCount = 0;

  Weblink? inspectedWeblink;
  bool addingNewLink = false;
  bool bulkAdding = false;
  String? bulkAddInitialText;
  Set<String> bulkExistingUrls = {};
  String? initialAddUrl;
  String? initialAddTitle;
  String? initialAddDescription;
  final Set<int> selectedIds = {};
  int trashTabIndex = 0;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(handleHardwareKey);
    // ClearURLs rules are loaded after the first frame so compiling the rule
    // set never blocks startup. Cleaning uses the built-in fallback patterns
    // until the rules finish loading.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UrlTrackerCleaner.instance.ensureLoaded();
    });
    init();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(handleHardwareKey);
    bridgeServer.stop();
    searchDebounce?.cancel();
    searchCtrl.dispose();
    super.dispose();
  }

  Future<void> init() async {
    try {
      if (widget.repository != null) {
        repository = widget.repository;
      } else {
        final db = await AppDatabase.instance.database;
        repository = LinkRepository(db);
      }
      await refresh();
      if (Platform.isWindows && widget.startBridge) {
        final started = await bridgeServer.start(onIncomingBrowserLink);
        if (!started && mounted) {
          showNotice(
            'Could not start browser bridge on port ${AppConstants.localBridgePort}.',
            title: 'Browser Bridge',
            variant: AppNoticeVariant.warning,
          );
        }
      }
      final initialIncomingLink = widget.initialIncomingLink;
      if (initialIncomingLink != null) {
        await onIncomingBrowserLink(initialIncomingLink);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  Future<List<Weblink>> _loadWeblinks() {
    final search = searchCtrl.text.trim();
    return repository!.getWeblinks(
      category: selection.mode == NavMode.category ? selection.category : null,
      collectionId: selection.mode == NavMode.collectionDetail
          ? selection.collectionId
          : null,
      tagId: selection.mode == NavMode.tagDetail ? selection.tagId : null,
      filterCollectionIds: selection.filterCollectionIds,
      filterTagIds: selection.filterTagIds,
      domain: selection.mode == NavMode.domain ? selection.domain : null,
      domainGroupId: selection.mode == NavMode.domainGroup
          ? selection.domainGroupId
          : null,
      search: search.isEmpty ? null : search,
      starredOnly: selection.mode == NavMode.starred,
      queueOnly: selection.mode == NavMode.readingQueue,
      sort: sort,
    );
  }

  /// Re-resolves the inspector and prunes selection after a weblink reload.
  void _applyWeblinks(List<Weblink> weblinks) {
    Weblink? nextInspected;
    if (inspectedWeblink != null) {
      final matches = weblinks.where((w) => w.id == inspectedWeblink!.id);
      if (matches.isNotEmpty) {
        nextInspected = matches.first;
      }
    }
    final visibleIds = weblinks.map((w) => w.id).toSet();
    selectedIds.removeWhere((id) => !visibleIds.contains(id));
    webLinks = weblinks;
    inspectedWeblink = nextInspected;
  }

  /// Searches/sorts/navigation changes only need the link list and its
  /// selection state; sidebar counts, taxonomy, and domain rules are untouched.
  Future<void> refreshWeblinksOnly() async {
    if (repository == null) return;
    final weblinks = await _loadWeblinks();
    if (!mounted) return;
    setState(() {
      _applyWeblinks(weblinks);
      loading = false;
    });
  }

  Future<void> refresh() async {
    final repo = repository;
    if (repo == null) return;

    // Only the Trash view needs fully hydrated TrashItems. Everywhere else a
    // single COUNT(*) is enough for the sidebar badge.
    // Sequential on purpose: sqflite serializes work on one connection, and
    // concurrent rawQuery calls deadlock under fake-async test clocks.
    final weblinks = await _loadWeblinks();
    final collectionsNext = await repo.getCollections();
    final tagsNext = await repo.getTags();
    final trashNext = selection.mode == NavMode.trash
        ? await repo.getTrashItems()
        : const <TrashItem>[];
    final counts = await repo.getSidebarCounts();
    final paramRules = await repo.getDomainParamRules();
    final groups = await repo.getDomainGroups();
    final trashCnt = await repo.getTrashCount();

    if (!mounted) return;
    _applyWeblinks(weblinks);

    setState(() {
      collections = collectionsNext;
      tags = tagsNext;
      trash = trashNext;
      trashCount = trashCnt;
      categoryCounts = counts.categoryCounts;
      totalLinksCount = counts.total;
      starredCount = counts.starredCount;
      queueCount = counts.queueCount;
      domainParamRules = paramRules;
      domainGroups = groups;
      loading = false;
    });
  }

  void onSearchChanged(String _) {
    searchDebounce?.cancel();
    searchDebounce = Timer(
      const Duration(milliseconds: 200),
      refreshWeblinksOnly,
    );
  }

  void showNotice(
    String message, {
    String? title,
    AppNoticeVariant variant = AppNoticeVariant.normal,
    Duration duration = const Duration(seconds: 5),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    AppNotice.show(
      context,
      message,
      title: title,
      variant: variant,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  void showNoticePayload(NoticePayload? payload) {
    if (payload == null || !mounted) return;
    showNotice(payload.message, title: payload.title, variant: payload.variant);
  }

  /// Rebuilds the screen after state changes (used by the split extensions).
  void rebuild(VoidCallback fn) => setState(fn);

  bool get isWeblinksView => selection.isWeblinksView;

  bool get isTextFieldFocused =>
      FocusManager.instance.primaryFocus?.context?.widget is EditableText;

  String get windowTitle => SidebarSelectionLabel.windowTitle(
    selection: selection,
    selectedIds: selectedIds,
    webLinks: webLinks,
    collections: collections,
    tags: tags,
    domainGroups: domainGroups,
  );

  Future<int?> _createCollectionAndRefresh(String title) async {
    final id = await repository?.addCollection(title: title);
    await refresh();
    return id;
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (error != null) {
      return Scaffold(
        body: Center(
          child: Text(
            'Database error: $error',
            style: AppTypography.body.copyWith(color: AppColors.error),
          ),
        ),
      );
    }

    final showInspector =
        isWeblinksView &&
        (inspectedWeblink != null || addingNewLink || bulkAdding);

    return Scaffold(
      body: Column(
        children: [
          WindowTitleBar(title: windowTitle),
          Expanded(
            child: Row(
              children: [
                SidebarNav(
                  selection: selection,
                  totalLinksCount: totalLinksCount,
                  starredCount: starredCount,
                  queueCount: queueCount,
                  categoryCounts: categoryCounts,
                  collections: collections,
                  tags: tags,
                  trashCount: trashCount,
                  onSelect: (sel) {
                    setState(() {
                      selection = sel;
                      inspectedWeblink = null;
                      selectedIds.clear();
                    });
                    refresh();
                  },
                  onAddCollection: () => openCollectionDialog(),
                  onAddTag: () => openTagDialog(),
                  onOpenDatabaseInfo: openDatabaseInfoDialog,
                ),
                Expanded(
                  child: Column(
                    children: [
                      buildToolbar(),
                      HomeSelectionBar(
                        selection: selection,
                        selectedCount: selectedIds.length,
                        webLinksCount: webLinks.length,
                        collectionsCount: collections.length,
                        tagsCount: tags.length,
                        onSelectAllWeblinks: () => setState(
                          () => selectedIds.addAll(webLinks.map((w) => w.id)),
                        ),
                        onSelectAllCollections: () => setState(
                          () =>
                              selectedIds.addAll(collections.map((c) => c.id)),
                        ),
                        onSelectAllTags: () => setState(
                          () => selectedIds.addAll(tags.map((t) => t.id)),
                        ),
                        onClearSelection: () =>
                            setState(() => selectedIds.clear()),
                        onBulkCategory: (cat) async {
                          final notice =
                              await SelectionActions.bulkUpdateCategory(
                                repository,
                                selectedIds,
                                cat,
                              );
                          showNoticePayload(notice);
                          await refresh();
                        },
                        onBulkCollections: bulkAssignCollections,
                        onBulkTags: bulkAssignTags,
                        onBulkTrashWeblinks: () async {
                          final ids = selectedIds.toList();
                          final notice =
                              await SelectionActions.bulkTrashWeblinks(
                                repository,
                                ids,
                              );
                          setState(() => selectedIds.clear());
                          showNoticePayload(notice);
                          await refresh();
                        },
                        onBulkTrashCollections: () async {
                          final ids = selectedIds.toList();
                          final notice =
                              await SelectionActions.bulkTrashCollections(
                                repository,
                                ids,
                              );
                          setState(() => selectedIds.clear());
                          showNoticePayload(notice);
                          await refresh();
                        },
                        onBulkTrashTags: () async {
                          final ids = selectedIds.toList();
                          final notice = await SelectionActions.bulkTrashTags(
                            repository,
                            ids,
                          );
                          setState(() => selectedIds.clear());
                          showNoticePayload(notice);
                          await refresh();
                        },
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(child: buildBody()),
                            if (showInspector && bulkAdding)
                              BulkAddPane(
                                initialText: bulkAddInitialText,
                                existingNormalizedUrls: bulkExistingUrls,
                                initialCategory:
                                    selection.mode == NavMode.category
                                    ? selection.category
                                    : null,
                                initialCollectionId:
                                    selection.mode == NavMode.collectionDetail
                                    ? selection.collectionId
                                    : null,
                                collections: collections,
                                tags: tags,
                                onCreateCollection: _createCollectionAndRefresh,
                                onSave: saveBulkAdd,
                                onClose: () => setState(() {
                                  bulkAdding = false;
                                  bulkAddInitialText = null;
                                }),
                              )
                            else if (showInspector)
                              WeblinkInspectorPane(
                                weblink: inspectedWeblink,
                                initialUrl: initialAddUrl,
                                initialTitle: initialAddTitle,
                                initialDescription: initialAddDescription,
                                collections: collections,
                                tags: tags,
                                domainRules: domainParamRules,
                                onCreateCollection: _createCollectionAndRefresh,
                                onSave: (res) => inspectedWeblink != null
                                    ? saveFromInspector(
                                        inspectedWeblink!.id,
                                        res,
                                      )
                                    : addFromInspector(res),
                                onToggleStar: inspectedWeblink == null
                                    ? null
                                    : () async {
                                        final notice =
                                            await WeblinkActions.toggleStar(
                                              repository,
                                              inspectedWeblink!,
                                            );
                                        showNoticePayload(notice);
                                        await refresh();
                                      },
                                onToggleQueue: inspectedWeblink == null
                                    ? null
                                    : () async {
                                        final notice =
                                            await WeblinkActions.toggleQueue(
                                              repository,
                                              inspectedWeblink!,
                                            );
                                        showNoticePayload(notice);
                                        await refresh();
                                      },
                                onOpenUrl: handleOpenUrl,
                                onCopyUrl: handleCopyUrl,
                                onTrash: inspectedWeblink == null
                                    ? null
                                    : () async {
                                        final notice =
                                            await WeblinkActions.trashWeblink(
                                              repository,
                                              inspectedWeblink!,
                                            );
                                        setState(() => inspectedWeblink = null);
                                        showNoticePayload(notice);
                                        await refresh();
                                      },
                                onClose: () => setState(() {
                                  inspectedWeblink = null;
                                  addingNewLink = false;
                                  initialAddUrl = null;
                                  initialAddTitle = null;
                                  initialAddDescription = null;
                                }),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
