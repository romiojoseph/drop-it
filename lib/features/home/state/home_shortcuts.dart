import 'package:flutter/services.dart';

enum HomeShortcutId {
  commandPalette,
  domainPalette,
  newWeblink,
  pasteQuickAdd,
  clearOrClose,
}

/// Declarative specification for a home-screen keyboard shortcut.
class HomeShortcutSpec {
  const HomeShortcutSpec({
    required this.id,
    required this.logicalKey,
    required this.keys,
    required this.tooltip,
    this.requiresControl = true,
    this.requiresNoTextFocus = false,
  });

  final HomeShortcutId id;
  final LogicalKeyboardKey logicalKey;
  final List<String> keys;
  final String tooltip;
  final bool requiresControl;
  final bool requiresNoTextFocus;
}

/// Single source of truth for home keyboard shortcuts, consumed by both the
/// hardware key handler and toolbar shortcut badges.
class HomeShortcuts {
  HomeShortcuts._();

  static const HomeShortcutSpec commandPalette = HomeShortcutSpec(
    id: HomeShortcutId.commandPalette,
    logicalKey: LogicalKeyboardKey.keyK,
    keys: ['Ctrl', 'K'],
    tooltip: 'Command Palette (Ctrl+K)',
  );

  static const HomeShortcutSpec domainPalette = HomeShortcutSpec(
    id: HomeShortcutId.domainPalette,
    logicalKey: LogicalKeyboardKey.keyD,
    keys: ['Ctrl', 'D'],
    tooltip: 'Domain Palette (Ctrl+D)',
  );

  static const HomeShortcutSpec newWeblink = HomeShortcutSpec(
    id: HomeShortcutId.newWeblink,
    logicalKey: LogicalKeyboardKey.keyN,
    keys: ['Ctrl', 'N'],
    tooltip: 'Add Link (Ctrl+N)',
  );

  static const HomeShortcutSpec pasteQuickAdd = HomeShortcutSpec(
    id: HomeShortcutId.pasteQuickAdd,
    logicalKey: LogicalKeyboardKey.keyV,
    keys: ['Ctrl', 'V'],
    tooltip: 'Paste URL (Ctrl+V)',
    requiresNoTextFocus: true,
  );

  static const HomeShortcutSpec clearOrClose = HomeShortcutSpec(
    id: HomeShortcutId.clearOrClose,
    logicalKey: LogicalKeyboardKey.escape,
    keys: ['Esc'],
    tooltip: 'Clear Selection / Close',
    requiresControl: false,
    requiresNoTextFocus: true,
  );

  static const List<HomeShortcutSpec> all = [
    commandPalette,
    domainPalette,
    newWeblink,
    pasteQuickAdd,
    clearOrClose,
  ];

  /// Matches a [KeyEvent] against [all] shortcuts, or returns `null`.
  static HomeShortcutId? match(
    LogicalKeyboardKey key, {
    required bool isControlPressed,
    required bool isTextFieldFocused,
  }) {
    for (final spec in all) {
      if (spec.logicalKey != key) continue;
      if (spec.requiresControl && !isControlPressed) continue;
      if (spec.requiresNoTextFocus && isTextFieldFocused) continue;
      return spec.id;
    }
    return null;
  }
}
