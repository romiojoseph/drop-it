import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drop/core/constants/app_constants.dart';
import 'package:flutter_test/flutter_test.dart';

String _deriveExtensionIdFromBase64Key(String base64Key) {
  final derBytes = base64Decode(base64Key);
  final digest = sha256.convert(derBytes).bytes;
  final buf = StringBuffer();
  for (var i = 0; i < 16; i++) {
    final byte = digest[i];
    buf.writeCharCode('a'.codeUnitAt(0) + (byte >> 4));
    buf.writeCharCode('a'.codeUnitAt(0) + (byte & 0x0f));
  }
  return buf.toString();
}

void main() {
  group('Bridge and category contracts', () {
    test('extension ID derived from public key matches configured origin', () {
      final contract = jsonDecode(
        File('config/bridge_contract.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final key = contract['key'] as String;
      final origin = contract['origin'] as String;
      final port = contract['port'] as int;
      final protocolScheme = contract['protocol_scheme'] as String;

      final derivedId = _deriveExtensionIdFromBase64Key(key);
      final expectedOrigin = 'chrome-extension://$derivedId/';

      expect(origin, expectedOrigin);
      expect(AppConstants.localBridgeExtensionOrigin, expectedOrigin);
      expect(AppConstants.localBridgePort, port);
      expect(AppConstants.incomingLinkProtocolScheme, protocolScheme);

      final manifest = jsonDecode(
        File('browser_extension/manifest.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(manifest['key'], key);
      expect(manifest['permissions'], contract['permissions']);
      expect(manifest['host_permissions'], contract['host_permissions']);
      expect(
        manifest['host_permissions'],
        contains('http://127.0.0.1:$port/*'),
      );
      expect(manifest['permissions'], contains('nativeMessaging'));

      final commands = manifest['commands'] as Map<String, dynamic>;
      final execAction = commands['_execute_action'] as Map<String, dynamic>;
      final shortcut = contract['shortcut'] as Map<String, dynamic>;
      expect(
        (execAction['suggested_key'] as Map<String, dynamic>)['default'],
        shortcut['default'],
      );
      expect(execAction['description'], shortcut['description']);

      final backgroundJs = File('browser_extension/background.js')
          .readAsStringSync();
      expect(
        backgroundJs,
        contains("const BRIDGE_URL = 'http://127.0.0.1:$port/add';"),
      );
      expect(
        File('windows/runner/native_host.cpp').readAsStringSync(),
        contains('L"$protocolScheme://add?payload="'),
      );
      expect(
        backgroundJs,
        contains("const NATIVE_HOST_NAME = 'com.dropit.native_host';"),
      );
      expect(backgroundJs, contains('chrome.runtime.sendNativeMessage('));
      expect(backgroundJs, isNot(contains('chrome.tabs.create(')));
    });

    test('AppConstants categories match config/categories.json', () {
      final config = jsonDecode(
        File('config/categories.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final defaultCat = config['defaultCategory'] as String;
      final entries = (config['categories'] as List<dynamic>)
          .cast<Map<String, dynamic>>();

      expect(AppConstants.defaultCategory, defaultCat);
      expect(
        AppConstants.categories,
        entries.map((e) => e['key'] as String).toList(),
      );
      expect(AppConstants.categoryLabels, {
        for (final entry in entries)
          entry['key'] as String: entry['label'] as String,
      });
    });
  });
}
