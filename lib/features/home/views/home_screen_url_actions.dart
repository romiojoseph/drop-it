import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/db_constants.dart';
import '../../../core/utils/url_launcher_helper.dart';
import '../../../core/utils/url_metadata_fetcher.dart';
import '../../../core/utils/url_tracker_cleaner.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/repositories/link_repository.dart';
import '../state/home_shortcuts.dart';
import '../widgets/url_action_dialog.dart';
import 'home_screen.dart';
import 'home_screen_crud.dart';
import 'home_screen_dialogs.dart';

/// Keyboard shortcuts, tracker-aware URL opening/copying, and clipboard quick-add.
extension HomeScreenUrlActions on HomeScreenState {
  bool handleHardwareKey(KeyEvent event) {
    if (!mounted || event is! KeyDownEvent) return false;

    final modalActive = ModalRoute.of(context)?.isCurrent != true;
    if (modalActive) return false;

    final matched = HomeShortcuts.match(
      event.logicalKey,
      isControlPressed: HardwareKeyboard.instance.isControlPressed,
      isTextFieldFocused: isTextFieldFocused,
    );

    switch (matched) {
      case HomeShortcutId.commandPalette:
        openCommandPalette();
        return true;
      case HomeShortcutId.domainPalette:
        openDomainPalette();
        return true;
      case HomeShortcutId.newWeblink:
        openWeblinkEditor();
        return true;
      case HomeShortcutId.pasteQuickAdd:
        handleClipboardQuickAdd();
        return true;
      case HomeShortcutId.clearOrClose:
        if (selectedIds.isNotEmpty) {
          rebuild(() => selectedIds.clear());
          return true;
        }
        if (inspectedWeblink != null || addingNewLink || bulkAdding) {
          rebuild(() {
            inspectedWeblink = null;
            addingNewLink = false;
            initialAddUrl = null;
            initialAddTitle = null;
            initialAddDescription = null;
            bulkAdding = false;
            bulkAddInitialText = null;
          });
          return true;
        }
        return false;
      case null:
        return false;
    }
  }

  Future<String?> resolveTargetUrlForAction(
    String rawUrl,
    UrlActionMode mode,
  ) async {
    if (HardwareKeyboard.instance.isShiftPressed) {
      return rawUrl;
    }

    final cleanResult = UrlTrackerCleaner.instance.clean(
      rawUrl,
      domainRules: domainParamRules,
    );
    if (!cleanResult.hasChanges) {
      return cleanResult.cleanedUrl;
    }

    final choice = await showDialog<UrlActionChoice>(
      context: context,
      builder: (_) => UrlActionDialog(mode: mode, result: cleanResult),
    );
    if (choice == null) return null;

    if (choice.rememberForDomain &&
        cleanResult.domain.isNotEmpty &&
        cleanResult.removedParams.isNotEmpty &&
        repository != null) {
      final action = choice.useTrimmed
          ? DbConstants.paramActionStrip
          : DbConstants.paramActionKeep;
      for (final param in cleanResult.removedParams) {
        await repository!.saveDomainParamRule(
          domain: cleanResult.domain,
          paramName: param.name,
          action: action,
        );
      }
      domainParamRules = await repository!.getDomainParamRules();
    }

    return choice.selectedUrl;
  }

  Future<void> handleOpenUrl(String rawUrl) async {
    final target = await resolveTargetUrlForAction(rawUrl, UrlActionMode.open);
    if (target == null) return;
    await UrlLauncherHelper.openUrl(target);
  }

  Future<void> handleCopyUrl(String rawUrl) async {
    final target = await resolveTargetUrlForAction(rawUrl, UrlActionMode.copy);
    if (target == null) return;
    await Clipboard.setData(ClipboardData(text: target));
    if (!mounted) return;
    showNotice(
      'Link copied to clipboard.',
      title: 'Copied',
      variant: AppNoticeVariant.info,
      duration: const Duration(seconds: 3),
    );
  }

  Future<void> handleClipboardQuickAdd() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final rawText = data?.text?.trim() ?? '';
    if (rawText.isEmpty || !mounted) return;

    final urls = UrlMetadataFetcher.extractUrls(rawText);
    if (urls.isEmpty) return;

    if (urls.length == 1) {
      await openWeblinkEditor(initialUrl: urls.first);
    } else {
      await openBulkAddDialog(initialText: rawText);
    }
  }
}
