import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/setup/window_setup.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/incoming_link_payload.dart';
import '../../../data/models/weblink.dart';
import '../../../data/repositories/link_repository.dart';
import '../state/notice_messages.dart';
import '../state/taxonomy_selection.dart';
import '../state/weblink_form_controller.dart';
import '../widgets/dialog_actions.dart';
import '../widgets/weblink_taxonomy_sections.dart';
import 'home_screen.dart';

/// Weblink CRUD, bulk assignments, and trash actions for the home screen.
extension HomeScreenCrud on HomeScreenState {
  Future<void> onIncomingBrowserLink(IncomingLinkPayload payload) async {
    if (!mounted) return;
    await WindowSetup.showAndFocus();
    if (!mounted) return;
    await openWeblinkEditor(
      initialUrl: payload.url,
      initialTitle: payload.title,
      initialDescription: payload.description,
    );
  }

  Future<void> openWeblinkEditor({
    Weblink? existing,
    String? initialUrl,
    String? initialTitle,
    String? initialDescription,
  }) async {
    rebuild(() {
      inspectedWeblink = existing;
      addingNewLink = existing == null;
      initialAddUrl = initialUrl;
      initialAddTitle = initialTitle;
      initialAddDescription = initialDescription;
    });
  }

  Future<void> addFromInspector(WeblinkFormResult result) async {
    if (repository == null) return;
    await repository!.addWeblink(
      title: result.title,
      url: result.url,
      description: result.description,
      notes: result.notes,
      category: result.category,
      inQueue: result.inQueue,
      collectionIds: result.collectionIds,
      tagNames: result.tagNames,
    );
    if (!mounted) return;
    rebuild(() {
      addingNewLink = false;
      initialAddUrl = null;
      initialAddTitle = null;
      initialAddDescription = null;
    });
    showNotice(
      '"${result.title}" added to your library.',
      title: 'Link Added',
      variant: AppNoticeVariant.success,
    );
    await refresh();
  }

  Future<void> saveFromInspector(int id, WeblinkFormResult result) async {
    if (repository == null) return;
    await repository!.updateWeblink(
      id: id,
      title: result.title,
      url: result.url,
      description: result.description,
      notes: result.notes,
      category: result.category,
      inQueue: result.inQueue,
      collectionIds: result.collectionIds,
      tagNames: result.tagNames,
    );
    showNotice(
      'Saved changes to "${result.title}".',
      title: 'Changes Saved',
      variant: AppNoticeVariant.success,
    );
    await refresh();
  }

  Future<void> bulkAssignCollections() async {
    final chosen = <int>{};
    final filterCtrl = TextEditingController();
    var localCollections = List.of(collections);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> addCollection() async {
            if (repository == null) return;
            final id = await TaxonomySelection.addOrSelectCollection(
              rawTitle: filterCtrl.text,
              collections: localCollections,
              selectedCollectionIds: chosen,
              createCollection: (title) async {
                final newId = await repository!.addCollection(title: title);
                localCollections = await repository!.getCollections();
                return newId;
              },
            );
            if (id == null) return;
            setDialogState(() => filterCtrl.clear());
          }

          return AppDialog(
            size: AppDialogSize.medium,
            title: Text(
              'Add ${plural(selectedIds.length, 'link')} to Collections',
            ),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: CollectionPickerSection(
                  filterController: filterCtrl,
                  collections: localCollections,
                  selectedCollectionIds: chosen,
                  onFilterChanged: () => setDialogState(() {}),
                  onAddCollection: addCollection,
                  onToggleCollection: (cId, selected) {
                    setDialogState(
                      () => TaxonomySelection.toggleSetItem(
                        chosen,
                        cId,
                        selected,
                      ),
                    );
                  },
                ),
              ),
            ),
            actions: buildDialogActions(
              context: ctx,
              confirmLabel: 'Apply',
              onCancel: () => Navigator.pop(ctx, false),
              onConfirm: () => Navigator.pop(ctx, true),
            ),
          );
        },
      ),
    );
    filterCtrl.dispose();
    if (confirmed == true && chosen.isNotEmpty) {
      await repository?.bulkAddCollections(
        selectedIds.toList(),
        chosen.toList(),
      );
      showNoticePayload(
        NoticeMessages.bulkCollectionsAssigned(
          selectedIds.length,
          chosen.length,
        ),
      );
      await refresh();
    }
  }

  Future<void> bulkAssignTags() async {
    final chosen = <String>{};
    final newTagCtrl = TextEditingController();
    final available = tags.map((t) => t.name).toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          void addTag() {
            final added = TaxonomySelection.addCustomTag(
              newTagCtrl.text,
              availableTagNames: available,
              selectedTags: chosen,
            );
            if (!added) return;
            setDialogState(() => newTagCtrl.clear());
          }

          return AppDialog(
            size: AppDialogSize.medium,
            title: Text('Add Tags to ${plural(selectedIds.length, 'link')}'),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: TagPickerSection(
                  newTagController: newTagCtrl,
                  availableTagNames: available,
                  selectedTags: chosen,
                  onAddCustomTag: addTag,
                  onToggleTag: (t, selected) {
                    setDialogState(
                      () =>
                          TaxonomySelection.toggleSetItem(chosen, t, selected),
                    );
                  },
                ),
              ),
            ),
            actions: buildDialogActions(
              context: ctx,
              confirmLabel: 'Apply',
              onCancel: () => Navigator.pop(ctx, false),
              onConfirm: () => Navigator.pop(ctx, true),
            ),
          );
        },
      ),
    );
    newTagCtrl.dispose();

    if (confirmed == true && chosen.isNotEmpty) {
      await repository?.bulkAddTags(selectedIds.toList(), chosen.toList());
      showNoticePayload(
        NoticeMessages.bulkTagsAssigned(chosen.length, selectedIds.length),
      );
      await refresh();
    }
  }

  Future<void> confirmEmptyTrash() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppDialog(
        title: const Text('Empty Trash?'),
        content: Text(
          'This will permanently delete all ${plural(trashCount, 'item')} in Trash. This cannot be undone.',
          style: AppTypography.body.copyWith(color: AppColors.neutral11),
        ),
        actions: buildDialogActions(
          context: ctx,
          confirmLabel: 'Empty Bin',
          isDanger: true,
          onCancel: () => Navigator.pop(ctx, false),
          onConfirm: () => Navigator.pop(ctx, true),
        ),
      ),
    );
    if (confirmed == true) {
      await repository?.emptyTrash();
      showNotice(
        'Permanently deleted all items from Trash.',
        title: 'Trash Emptied',
        variant: AppNoticeVariant.danger,
      );
      await refresh();
    }
  }
}
