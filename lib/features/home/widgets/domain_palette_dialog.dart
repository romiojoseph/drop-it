import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/domain_group.dart';
import '../state/notice_messages.dart';
import 'palette_shell.dart';

/// Selection returned from [DomainPaletteDialog].
class DomainPaletteSelection {
  const DomainPaletteSelection.domain(this.domain) : groupId = null;
  const DomainPaletteSelection.group(this.groupId) : domain = null;

  final String? domain;
  final int? groupId;
}

/// Searchable Ctrl+D modal listing domain groups and canonical domains
/// with active link counts and a Manage button.
class DomainPaletteDialog extends StatefulWidget {
  const DomainPaletteDialog({
    super.key,
    required this.groups,
    required this.domains,
    required this.onManage,
  });

  final List<DomainGroup> groups;
  final List<MapEntry<String, int>> domains;
  final Future<void> Function() onManage;

  @override
  State<DomainPaletteDialog> createState() => _DomainPaletteDialogState();
}

class _DomainPaletteDialogState extends State<DomainPaletteDialog> {
  final TextEditingController _queryCtrl = TextEditingController();

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _queryCtrl.text.trim().toLowerCase();

    final filteredGroups = q.isEmpty
        ? widget.groups
        : widget.groups
              .where(
                (g) =>
                    g.name.toLowerCase().contains(q) ||
                    g.domains.any((d) => d.toLowerCase().contains(q)),
              )
              .toList();

    final filteredDomains = q.isEmpty
        ? widget.domains
        : widget.domains.where((e) => e.key.toLowerCase().contains(q)).toList();

    final entries = <PaletteItem<DomainPaletteSelection>>[
      for (final g in filteredGroups)
        PaletteItem(
          icon: PhosphorIconsDuotone.squaresFour,
          iconColor: AppColors.info,
          title: g.name,
          subtitle: g.domains.isEmpty
              ? 'Domain group · ${plural(g.linkCount, 'link')}'
              : g.domains.join(', '),
          badgeText: '${g.linkCount}',
          value: DomainPaletteSelection.group(g.id),
        ),
      for (final d in filteredDomains)
        PaletteItem(
          icon: PhosphorIconsDuotone.globe,
          iconColor: AppColors.primary9,
          title: d.key,
          subtitle: 'Domain · ${plural(d.value, 'link')}',
          badgeText: '${d.value}',
          value: DomainPaletteSelection.domain(d.key),
        ),
    ];

    return PaletteShell<DomainPaletteSelection>(
      controller: _queryCtrl,
      hintText: 'Search domains or groups...',
      emptyText: 'No matching domains or groups.',
      items: entries,
      onChanged: (_) => setState(() {}),
      onSelect: (selection) => Navigator.pop(context, selection),
      headerTrailing: AppButton.outlinedIcon(
        size: AppButtonSize.medium,
        onPressed: () async {
          Navigator.pop(context);
          await widget.onManage();
        },
        icon: const PhosphorIcon(
          PhosphorIconsRegular.slidersHorizontal,
          size: 18,
        ),
        label: const Text('Manage'),
      ),
    );
  }
}
