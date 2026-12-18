import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drop/core/utils/http_body_reader.dart';
import 'package:drop/core/utils/network_target_guard.dart';
import 'package:drop/core/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test_helpers.dart';

void main() {
  group('HttpBodyReader & NetworkTargetGuard', () {
    test('reads bounded stream and enforces maxBytes and timeout', () async {
      final ok = await HttpBodyReader.read(
        Stream.value(utf8.encode('hello')),
        maxBytes: 16,
        timeout: const Duration(seconds: 2),
      );
      expect(ok.status, HttpBodyStatus.ok);
      expect(utf8.decode(ok.bytes!), 'hello');

      final tooBigDeclared = await HttpBodyReader.read(
        Stream.value(utf8.encode('hello')),
        maxBytes: 4,
        timeout: const Duration(seconds: 2),
        contentLength: 10,
      );
      expect(tooBigDeclared.status, HttpBodyStatus.tooLarge);

      final tooBigStream = await HttpBodyReader.read(
        Stream.fromIterable([
          utf8.encode('abc'),
          utf8.encode('def'),
        ]),
        maxBytes: 4,
        timeout: const Duration(seconds: 2),
        drainRemainingOnOverflow: true,
      );
      expect(tooBigStream.status, HttpBodyStatus.tooLarge);

      final timedOut = await HttpBodyReader.read(
        StreamController<List<int>>().stream,
        maxBytes: 16,
        timeout: const Duration(milliseconds: 20),
      );
      expect(timedOut.status, HttpBodyStatus.timeout);
    });

    test('fetchFollowingPublicRedirects rejects private initial target', () async {
      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      final res = await NetworkTargetGuard.fetchFollowingPublicRedirects(
        client,
        Uri.parse('http://127.0.0.1:8080/'),
      );
      expect(res.failure, PublicRedirectFailure.invalidInitialTarget);
    });
  });

  group('Phase 6 consolidated widgets', () {
    testWidgets('AppModal and AppHoverTap render and respond to tap', (
      tester,
    ) async {
      var tapped = false;
      await pumpInScaffold(
        tester,
        AppModal(
          size: AppModalSize.small,
          child: AppHoverTap(
            padding: const EdgeInsets.all(12),
            onTap: () => tapped = true,
            decorationBuilder: (hovered, _) => BoxDecoration(
              color: hovered ? Colors.blue : Colors.grey,
            ),
            child: const Text('Tap me'),
          ),
        ),
      );

      expect(find.byType(Dialog), findsOneWidget);
      await tester.tap(find.text('Tap me'));
      expect(tapped, isTrue);
    });
  });
}
