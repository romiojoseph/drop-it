import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/local/app_database.dart';
import '../../../data/models/collection_model.dart';
import '../../../data/models/domain_group.dart';
import '../../../data/models/tag_model.dart';
import '../../../data/repositories/link_repository.dart';
import '../../../data/services/weblink_export_service.dart';
import '../state/notice_messages.dart';
import '../state/sidebar_selection.dart';
import '../widgets/bulk_add_pane.dart';
import '../widgets/command_palette_dialog.dart';
import '../widgets/database_info_dialog.dart';
import '../widgets/domain_manager_dialog.dart';
import '../widgets/domain_palette_dialog.dart';
import '../widgets/name_dialog.dart';
import 'home_screen.dart';
import 'home_screen_body.dart';

/// Dialog and palette flows: bulk add, export, domain/command palettes, taxonomy editors.
extension HomeScreenDialogs on HomeScreenState {
  Future<void> openBulkAddDialog({String? initialText}) async {
    final repo = repository;
    if (repo == null) return;

    final existingKeys = await repo.getExistingNormalizedUrls();
    if (!mounted) return;

    rebuild(() {
      inspectedWeblink = null;
      addingNewLink = false;
      bulkAdding = true;
      bulkAddInitialText = initialText;
      bulkExistingUrls = existingKeys;
    });
  }

  Future<void> saveBulkAdd(BulkAddResult result) async {
    final repo = repository;
    if (repo == null) return;

    final inserted = await repo.bulkInsertWeblinks(
      items: result.items,
      category: result.category,
      inQueue: result.inQueue,
      collectionIds: result.collectionIds,
      tagNames: result.tagNames,
    );

    if (mounted) {
      rebuild(() {
        bulkAdding = false;
        bulkAddInitialText = null;
      });
    }

    final skippedNote = result.skippedDuplicates > 0
        ? ' (${plural(result.skippedDuplicates, 'duplicate')} skipped)'
        : '';
    final failedNote = result.failedFetchUrls.isNotEmpty
        ? ' · Metadata fetch failed for ${result.failedFetchUrls.length}: ${result.failedFetchUrls.join(', ')}'
        : '';
    showNotice(
      'Added ${plural(inserted, 'link')}$skippedNote$failedNote.',
      title: result.failedFetchUrls.isNotEmpty
          ? 'Bulk Add Finished with Warnings'
          : 'Bulk Add Complete',
      variant: result.failedFetchUrls.isNotEmpty
          ? AppNoticeVariant.warning
          : AppNoticeVariant.success,
      duration: result.failedFetchUrls.isNotEmpty
          ? const Duration(seconds: 5)
          : const Duration(seconds: 3),
    );
    await refresh();
  }

  Future<void> openDatabaseInfoDialog() async {
    final repo = repository;
    if (repo == null) return;
    final dbPath = await AppDatabase.instance.getDatabasePath();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => DatabaseInfoDialog(
        dbPath: dbPath,
        onCheckAndRepair: () async {
          final res = await repo.checkAndRepair();
          await refresh();
          return res;
        },
      ),
    );
  }

  Future<void> exportCurrentList(ExportFormat format) async {
    if (webLinks.isEmpty) {
      showNotice(
        'There are no links in the current view to export.',
        title: 'Nothing to Export',
        variant: AppNoticeVariant.warning,
      );
      return;
    }

    final trimChoice = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppDialog(
        title: Text('Export ${format.label}'),
        content: Text(
          'Export ${plural(webLinks.length, 'link')} with trackers trimmed, or keep URLs as saved?',
          style: AppTypography.body.copyWith(color: AppColors.neutral11),
        ),
        actions: [
          AppButton.text(
            textColor: AppColors.neutral11,
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          const Spacer(),
          AppButton.outlined(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Original URLs'),
          ),
          AppButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Trim Trackers'),
          ),
        ],
      ),
    );
    if (trimChoice == null || !mounted) return;

    final collectionsById = {for (final c in collections) c.id: c};
    final path = await WeblinkExporter.export(
      weblinks: webLinks,
      format: format,
      collectionsById: collectionsById,
      viewLabel: headerTitle(),
      trimTrackers: trimChoice,
      domainRules: domainParamRules,
    );
    if (!mounted) return;
    AppNotice.show(
      context,
      'Exported ${plural(webLinks.length, 'link')} to $path.',
      title: 'Export Complete',
      variant: AppNoticeVariant.success,
      duration: const Duration(seconds: 4),
      actionLabel: Platform.isWindows ? 'Show in Folder' : null,
      onAction: Platform.isWindows
          ? () {
              Process.run('explorer.exe', ['/select,$path']);
            }
          : null,
    );
  }

  Future<void> openDomainManager() async {
    final repo = repository;
    if (repo == null) return;

    Future<
      ({
        List<DomainGroup> groups,
        Map<String, String> aliases,
        List<String> domains,
        Map<String, Map<String, String>> paramRules,
      })
    >
    loadData() async {
      // Fetch shared domain data once instead of reloading aliases/counts in
      // each of getDomainGroups() and getDomainCounts().
      final aliases = await repo.getDomainAliases();
      final paramRules = await repo.getDomainParamRules();
      final domainCounts = await repo.getDomainCounts(aliases: aliases);
      final groups = await repo.getDomainGroups(
        aliases: aliases,
        domainCounts: domainCounts,
      );
      domainParamRules = paramRules;
      return (
        groups: groups,
        aliases: aliases,
        domains: domainCounts.map((e) => e.key).toList()..sort(),
        paramRules: paramRules,
      );
    }

    final initial = await loadData();
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (_) => DomainManagerDialog(
        initialGroups: initial.groups,
        initialAliases: initial.aliases,
        availableDomains: initial.domains,
        initialParamRules: initial.paramRules,
        onReload: loadData,
        onSaveGroup: ({id, required name, required domains}) =>
            repo.saveDomainGroup(id: id, name: name, domains: domains),
        onDeleteGroup: repo.deleteDomainGroup,
        onSaveAlias: ({required aliasDomain, required canonicalDomain}) =>
            repo.saveDomainAlias(
              aliasDomain: aliasDomain,
              canonicalDomain: canonicalDomain,
            ),
        onDeleteAlias: repo.deleteDomainAlias,
        onSaveParamRule:
            ({required domain, required paramName, required action}) =>
                repo.saveDomainParamRule(
                  domain: domain,
                  paramName: paramName,
                  action: action,
                ),
        onDeleteParamRule: ({required domain, required paramName}) =>
            repo.deleteDomainParamRule(domain: domain, paramName: paramName),
      ),
    );
    await refresh();
  }

  Future<void> openDomainPalette() async {
    final repo = repository;
    if (repo == null) return;

    final aliases = await repo.getDomainAliases();
    final domains = await repo.getDomainCounts(aliases: aliases);
    final groups = await repo.getDomainGroups(
      aliases: aliases,
      domainCounts: domains,
    );
    if (!mounted) return;

    final chosen = await showDialog<DomainPaletteSelection>(
      context: context,
      builder: (_) => DomainPaletteDialog(
        groups: groups,
        domains: domains,
        onManage: openDomainManager,
      ),
    );
    if (chosen == null || !mounted) return;

    if (chosen.groupId != null) {
      rebuild(() {
        selection = SidebarSelection(
          mode: NavMode.domainGroup,
          domainGroupId: chosen.groupId,
        );
        inspectedWeblink = null;
      });
    } else if (chosen.domain != null) {
      rebuild(() {
        selection = SidebarSelection(
          mode: NavMode.domain,
          domain: chosen.domain,
        );
        inspectedWeblink = null;
      });
    }
    await refresh();
  }

  Future<void> openCommandPalette() async {
    final repo = repository;
    if (repo == null) return;

    final choice = await showDialog<CommandPaletteSelection>(
      context: context,
      builder: (_) => CommandPaletteDialog(
        collections: collections,
        tags: tags,
        onSearchWeblinks: (q) => repo.getWeblinks(
          search: q.trim().isEmpty ? null : q.trim(),
          sort: sort,
          limit: 15,
        ),
      ),
    );
    if (choice == null || !mounted) return;

    switch (choice.type) {
      case CommandMatchType.category:
        rebuild(() {
          selection = SidebarSelection(
            mode: NavMode.category,
            category: choice.category,
          );
          inspectedWeblink = null;
        });
        await refresh();
      case CommandMatchType.collection:
        rebuild(() {
          selection = SidebarSelection(
            mode: NavMode.collectionDetail,
            collectionId: choice.collectionId,
          );
          inspectedWeblink = null;
        });
        await refresh();
      case CommandMatchType.tag:
        rebuild(() {
          selection = SidebarSelection(
            mode: NavMode.tagDetail,
            tagId: choice.tagId,
          );
          inspectedWeblink = null;
        });
        await refresh();
      case CommandMatchType.weblink:
        rebuild(() {
          selection = const SidebarSelection(mode: NavMode.allLinks);
          inspectedWeblink = choice.weblink;
        });
        await refresh();
    }
  }

  Future<void> openCollectionDialog([CollectionModel? existing]) async {
    final isEditing = existing != null;
    final title = await showDialog<String>(
      context: context,
      builder: (_) => NameDialog(
        title: isEditing ? 'Edit Collection' : 'New Collection',
        hintText: 'Collection name',
        submitLabel: isEditing ? 'Save' : 'Create',
        initialValue: existing?.title ?? '',
      ),
    );
    if (title == null || repository == null) return;

    if (!isEditing) {
      await repository!.addCollection(title: title);
      showNotice(
        'Created collection "$title".',
        title: 'Collection Created',
        variant: AppNoticeVariant.success,
      );
    } else {
      await repository!.updateCollection(id: existing.id, title: title);
      showNotice(
        'Updated collection "$title".',
        title: 'Collection Updated',
        variant: AppNoticeVariant.success,
      );
    }
    await refresh();
  }

  Future<void> openTagDialog([TagModel? existing]) async {
    final isEditing = existing != null;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => NameDialog(
        title: isEditing ? 'Edit Tag' : 'New Tag',
        hintText: 'Tag name',
        submitLabel: isEditing ? 'Save' : 'Create',
        initialValue: existing?.name ?? '',
      ),
    );
    if (name == null || repository == null) return;

    if (!isEditing) {
      await repository!.addTag(name);
      showNotice(
        'Created tag "$name".',
        title: 'Tag Added',
        variant: AppNoticeVariant.success,
      );
    } else {
      await repository!.updateTag(existing.id, name);
      showNotice(
        'Renamed tag to "$name".',
        title: 'Tag Updated',
        variant: AppNoticeVariant.success,
      );
    }
    await refresh();
  }
}
