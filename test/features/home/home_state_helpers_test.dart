import 'package:drop/data/models/collection_model.dart';
import 'package:drop/data/models/domain_group.dart';
import 'package:drop/data/models/tag_model.dart';
import 'package:drop/data/models/weblink.dart';
import 'package:drop/data/repositories/link_repository.dart';
import 'package:drop/features/home/state/home_shortcuts.dart';
import 'package:drop/features/home/state/notice_messages.dart';
import 'package:drop/features/home/state/selection_actions.dart';
import 'package:drop/features/home/state/sidebar_selection.dart';
import 'package:drop/features/home/state/sidebar_selection_label.dart';
import 'package:drop/features/home/state/taxonomy_selection.dart';
import 'package:drop/features/home/state/weblink_actions.dart';
import 'package:drop/features/home/widgets/name_dialog.dart';
import 'package:drop/features/home/widgets/palette_shell.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../test_helpers.dart';

void main() {
  group('Phase 5 state helpers', () {
    test('TaxonomySelection toggles, adds sorted tags, and selects/creates collections', () async {
      final ids = <int>{};
      TaxonomySelection.toggleSetItem(ids, 1, true);
      expect(ids, {1});
      TaxonomySelection.toggleSetItem(ids, 1, false);
      expect(ids, isEmpty);

      final available = <String>['zeta'];
      final selectedTags = <String>{};
      expect(
        TaxonomySelection.addCustomTag(
          '  ',
          availableTagNames: available,
          selectedTags: selectedTags,
        ),
        isFalse,
      );
      expect(
        TaxonomySelection.addCustomTag(
          'alpha',
          availableTagNames: available,
          selectedTags: selectedTags,
        ),
        isTrue,
      );
      expect(available, ['alpha', 'zeta']);
      expect(selectedTags, {'alpha'});

      const collections = [CollectionModel(id: 10, title: 'Reading')];
      final selectedCols = <int>{};
      final existingId = await TaxonomySelection.addOrSelectCollection(
        rawTitle: 'reading',
        collections: collections,
        selectedCollectionIds: selectedCols,
        createCollection: (_) async => 99,
      );
      expect(existingId, 10);
      expect(selectedCols, {10});

      final createdId = await TaxonomySelection.addOrSelectCollection(
        rawTitle: 'New List',
        collections: collections,
        selectedCollectionIds: selectedCols,
        createCollection: (_) async => 42,
      );
      expect(createdId, 42);
      expect(selectedCols, {10, 42});
    });

    test('SidebarSelection toggles cross-filters cleanly', () {
      const sel = SidebarSelection(
        mode: NavMode.collectionDetail,
        collectionId: 5,
      );
      expect(sel.isWeblinksView, isTrue);

      final withTag = sel.toggleFilterTag(9);
      expect(withTag.mode, NavMode.allLinks);
      expect(withTag.filterCollectionIds, {5});
      expect(withTag.filterTagIds, {9});

      final toggledOff = withTag.toggleFilterCollection(5);
      expect(toggledOff.filterCollectionIds, isEmpty);
      expect(toggledOff.filterTagIds, {9});
    });

    test('SidebarSelectionLabel formats counts, lists, and titles', () {
      expect(formatCountLabel(12345), '12,345');
      expect(formatNameList(['A', 'B']), 'A + B');
      expect(formatNameList(['A', 'B', 'C', 'D']), 'A + B + C + 1 more');

      const collections = [CollectionModel(id: 1, title: 'Docs', itemCount: 2)];
      const tags = [TagModel(id: 2, name: 'dart', itemCount: 3)];
      const groups = [DomainGroup(id: 3, name: 'Video')];
      const links = [
        Weblink(id: 11, title: 'Home', url: 'https://a.example', category: 'links'),
      ];

      expect(
        SidebarSelectionLabel.windowTitle(
          selection: const SidebarSelection(mode: NavMode.collectionDetail, collectionId: 1),
          selectedIds: const {},
          webLinks: links,
          collections: collections,
          tags: tags,
          domainGroups: groups,
        ),
        'Docs',
      );

      expect(
        SidebarSelectionLabel.headerTitle(
          selection: const SidebarSelection(mode: NavMode.domainGroup, domainGroupId: 3),
          webLinksCount: 4,
          collections: collections,
          tags: tags,
          domainGroups: groups,
          trashCount: 1,
        ),
        'Video (4)',
      );
    });

    test('plural and NoticeMessages produce consistent labels', () {
      expect(plural(1, 'link'), '1 link');
      expect(plural(3, 'link'), '3 links');
      expect(NoticeMessages.starToggled('Dart', true).title, 'Starred');
      expect(NoticeMessages.bulkTagsAssigned(2, 1).message, 'Added 2 tags to 1 link.');
    });

    test('HomeShortcuts matches hardware keys and respects text focus', () {
      expect(
        HomeShortcuts.match(
          LogicalKeyboardKey.keyK,
          isControlPressed: true,
          isTextFieldFocused: true,
        ),
        HomeShortcutId.commandPalette,
      );
      expect(
        HomeShortcuts.match(
          LogicalKeyboardKey.keyV,
          isControlPressed: true,
          isTextFieldFocused: true,
        ),
        isNull,
      );
      expect(
        HomeShortcuts.match(
          LogicalKeyboardKey.escape,
          isControlPressed: false,
          isTextFieldFocused: false,
        ),
        HomeShortcutId.clearOrClose,
      );
    });

    test('WeblinkActions and SelectionActions mutate repository and return notices', () async {
      final db = await openTestDatabase();
      addTearDown(db.close);
      final repo = LinkRepository(db);

      final id = await repo.addWeblink(title: 'Test', url: 'https://test.example');
      final link = (await repo.getWeblinks()).single;

      final starNotice = await WeblinkActions.toggleStar(repo, link);
      expect(starNotice?.title, 'Starred');

      final catNotice = await SelectionActions.bulkUpdateCategory(
        repo,
        {id},
        'articles',
      );
      expect(catNotice?.message, contains('Articles'));
      expect((await repo.getWeblinks()).single.category, 'articles');

      final trashNotice = await SelectionActions.bulkTrashWeblinks(repo, [id]);
      expect(trashNotice?.title, 'Moved to Trash');
      expect(await repo.getWeblinks(), isEmpty);
    });
  });

  group('Phase 5 shared widgets', () {
    testWidgets('NameDialog submits trimmed name', (tester) async {
      String? result;
      await pumpInScaffold(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showDialog<String>(
                context: context,
                builder: (_) => const NameDialog(
                  title: 'New Tag',
                  hintText: 'Tag name',
                  submitLabel: 'Create',
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '  flutter  ');
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      expect(result, 'flutter');
    });

    testWidgets('PaletteShell renders items and fires onSelect', (tester) async {
      final ctrl = TextEditingController();
      addTearDown(ctrl.dispose);
      int? selected;

      await pumpInScaffold(
        tester,
        PaletteShell<int>(
          controller: ctrl,
          hintText: 'Search...',
          emptyText: 'Nothing found',
          items: const [
            PaletteItem(
              icon: PhosphorIconsDuotone.tag,
              title: 'First',
              subtitle: 'Item 1',
              badgeText: '5',
              value: 1,
            ),
          ],
          onChanged: (_) {},
          onSelect: (v) => selected = v,
        ),
      );

      expect(find.text('First'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      await tester.tap(find.text('First'));
      expect(selected, 1);
    });
  });
}
