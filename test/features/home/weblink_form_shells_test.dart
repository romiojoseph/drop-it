import 'package:drop/core/utils/url_metadata_fetcher.dart';
import 'package:drop/data/models/collection_model.dart';
import 'package:drop/data/models/tag_model.dart';
import 'package:drop/features/home/widgets/weblink_editor_dialog.dart';
import 'package:drop/features/home/widgets/weblink_inspector_pane.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test_helpers.dart';

void main() {
  setUpAll(loadClearUrlsRules);

  const collections = [CollectionModel(id: 1, title: 'Docs', itemCount: 1)];
  const tags = [TagModel(id: 1, name: 'dart', itemCount: 1)];

  group('WeblinkEditorDialog', () {
    testWidgets('shows invalid URL error, clears on edit, and saves valid link', (
      tester,
    ) async {
      WeblinkFormResult? result;

      await pumpInScaffold(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showDialog<WeblinkFormResult>(
                context: context,
                builder: (_) => const WeblinkEditorDialog(
                  collections: collections,
                  tags: tags,
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).first,
        'javascript:alert(1)',
      );
      await tester.tap(find.text('Save Link'));
      await tester.pump();

      expect(find.text('Enter a valid HTTP(S) URL.'), findsOneWidget);
      expect(result, isNull);

      await tester.enterText(find.byType(TextField).first, 'example.com/guide');
      await tester.pump();
      expect(find.text('Enter a valid HTTP(S) URL.'), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextField, 'Title'),
        'Example Guide',
      );
      await tester.tap(find.text('Save Link'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.url, 'https://example.com/guide');
      expect(result!.title, 'Example Guide');
    });

    testWidgets('fetches metadata and trims trackers in editor dialog', (
      tester,
    ) async {
      await pumpInScaffold(
        tester,
        WeblinkEditorDialog(
          collections: collections,
          tags: tags,
          metadataFetcher: (url) async => const UrlMetadata(
            title: 'Fetched Title',
            description: 'Fetched Description',
          ),
        ),
      );

      await tester.enterText(
        find.byType(TextField).first,
        'https://example.com/post?utm_source=newsletter',
      );
      await tester.pump();

      expect(find.text('Trim 1 tracker'), findsOneWidget);
      await tester.tap(find.text('Trim 1 tracker'));
      await tester.pump();

      final urlField = tester.widget<TextField>(find.byType(TextField).first);
      expect(urlField.controller!.text, 'https://example.com/post');
      expect(find.text('Trackers trimmed from URL.'), findsOneWidget);

      await tester.tap(find.text('Fetch'));
      await tester.pump();

      expect(find.text('Fetched Title'), findsOneWidget);
      expect(find.text('Fetched Description'), findsOneWidget);
      expect(find.text('Fetched metadata from page.'), findsOneWidget);

      // Flush pending URL debounce timer before test ends.
      await tester.pump(const Duration(milliseconds: 500));
    });
  });

  group('WeblinkInspectorPane', () {
    testWidgets('validates URL, fetches metadata, trims trackers, and saves', (
      tester,
    ) async {
      WeblinkFormResult? saved;

      await pumpInScaffold(
        tester,
        SizedBox(
          width: 480,
          height: 800,
          child: WeblinkInspectorPane(
            collections: collections,
            tags: tags,
            onSave: (res) async => saved = res,
            onClose: () {},
            metadataFetcher: (url) async => const UrlMetadata(
              title: 'Inspector Title',
              description: 'Inspector Desc',
            ),
          ),
        ),
      );

      await tester.tap(find.text('Save Link'));
      await tester.pump();
      expect(find.text('Enter a valid HTTP(S) URL.'), findsOneWidget);
      expect(saved, isNull);

      await tester.enterText(
        find.byType(TextField).first,
        'https://example.com/item?utm_medium=social',
      );
      await tester.pump();

      expect(find.text('Trim 1 tracker'), findsOneWidget);
      await tester.tap(find.text('Trim 1 tracker'));
      await tester.pump();

      final urlField = tester.widget<TextField>(find.byType(TextField).first);
      expect(urlField.controller!.text, 'https://example.com/item');

      await tester.tap(find.text('Fetch'));
      await tester.pump();
      expect(find.text('Inspector Title'), findsOneWidget);
      expect(find.text('Inspector Desc'), findsOneWidget);

      await tester.tap(find.text('Save Link'));
      await tester.pump();
      expect(saved, isNotNull);
      expect(saved!.url, 'https://example.com/item');
      expect(saved!.title, 'Inspector Title');

      // Flush pending URL debounce timer before test ends.
      await tester.pump(const Duration(milliseconds: 550));
    });
  });
}
