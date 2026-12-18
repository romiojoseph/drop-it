import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/db_constants.dart';
import '../../../data/models/domain_group.dart';
import '../state/notice_messages.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import 'checkbox_grid.dart';
import 'dialog_actions.dart';

/// Dialog for managing user-defined domain groups (e.g., Social Media, News)
/// and domain aliases (e.g., `youtu.be -> youtube.com`).
class DomainManagerDialog extends StatefulWidget {
  const DomainManagerDialog({
    super.key,
    required this.initialGroups,
    required this.initialAliases,
    required this.availableDomains,
    required this.onReload,
    required this.onSaveGroup,
    required this.onDeleteGroup,
    required this.onSaveAlias,
    required this.onDeleteAlias,
    this.initialParamRules = const {},
    this.onSaveParamRule,
    this.onDeleteParamRule,
  });

  final List<DomainGroup> initialGroups;
  final Map<String, String> initialAliases;
  final List<String> availableDomains;
  final Map<String, Map<String, String>> initialParamRules;
  final Future<
    ({
      List<DomainGroup> groups,
      Map<String, String> aliases,
      List<String> domains,
      Map<String, Map<String, String>> paramRules,
    })
  >
  Function()
  onReload;
  final Future<void> Function({
    int? id,
    required String name,
    required List<String> domains,
  })
  onSaveGroup;
  final Future<void> Function(int id) onDeleteGroup;
  final Future<void> Function({
    required String aliasDomain,
    required String canonicalDomain,
  })
  onSaveAlias;
  final Future<void> Function(String aliasDomain) onDeleteAlias;
  final Future<void> Function({
    required String domain,
    required String paramName,
    required String action,
  })?
  onSaveParamRule;
  final Future<void> Function({
    required String domain,
    required String paramName,
  })?
  onDeleteParamRule;

  @override
  State<DomainManagerDialog> createState() => _DomainManagerDialogState();
}

class _DomainManagerDialogState extends State<DomainManagerDialog> {
  late List<DomainGroup> _groups;
  late Map<String, String> _aliases;
  late List<String> _domains;
  late Map<String, Map<String, String>> _paramRules;
  List<({String domain, String param, String action})> _paramRuleEntries = [];
  int _tabIndex = 0;

  final TextEditingController _aliasCtrl = TextEditingController();
  final TextEditingController _canonicalCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _groups = widget.initialGroups;
    _aliases = widget.initialAliases;
    _domains = widget.availableDomains;
    _paramRules = widget.initialParamRules;
    _rebuildParamRuleEntries();
  }

  void _rebuildParamRuleEntries() {
    final entries = <({String domain, String param, String action})>[];
    for (final domain in _paramRules.keys.toList()..sort()) {
      final params = _paramRules[domain]!;
      for (final param in params.keys.toList()..sort()) {
        entries.add((domain: domain, param: param, action: params[param]!));
      }
    }
    _paramRuleEntries = entries;
  }

  @override
  void dispose() {
    _aliasCtrl.dispose();
    _canonicalCtrl.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final fresh = await widget.onReload();
    if (!mounted) return;
    setState(() {
      _groups = fresh.groups;
      _aliases = fresh.aliases;
      _domains = fresh.domains;
      _paramRules = fresh.paramRules;
      _rebuildParamRuleEntries();
    });
  }

  Future<void> _openGroupEditor([DomainGroup? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final filterCtrl = TextEditingController();
    final selected = {...?existing?.domains};
    final allDomains = {..._domains, ...selected}.toList()..sort();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final q = filterCtrl.text.trim().toLowerCase();
          final visibleDomains = q.isEmpty
              ? allDomains
              : allDomains.where((d) => d.toLowerCase().contains(q)).toList();

          return AppDialog(
            size: AppDialogSize.medium,
            title: Text(
              existing == null ? 'New Domain Group' : 'Edit Domain Group',
            ),
            content: SizedBox(
              width: 460,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppTextField(
                    controller: nameCtrl,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Group name (e.g. Social Media, News)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Domains (${selected.length} selected)',
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.neutral11,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppTextField(
                    controller: filterCtrl,
                    size: AppFieldSize.small,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Filter domains...',
                      prefixIcon: PhosphorIcon(
                        PhosphorIconsRegular.magnifyingGlass,
                        size: 16,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  CheckboxGrid(
                    itemCount: visibleDomains.length,
                    itemBuilder: (_, idx) {
                      final d = visibleDomains[idx];
                      final checked = selected.contains(d);
                      return AppCheckboxTile(
                        dense: true,
                        size: AppFieldSize.small,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: checked,
                        title: Text(
                          d,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.w600,
                            color: checked
                                ? AppColors.primary9
                                : AppColors.neutral11,
                          ),
                        ),
                        onChanged: (v) {
                          setDialogState(() {
                            if (v == true) {
                              selected.add(d);
                            } else {
                              selected.remove(d);
                            }
                          });
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
            actions: buildDialogActions(
              context: ctx,
              confirmLabel: 'Save',
              onConfirm: () => Navigator.pop(ctx, true),
              onCancel: () => Navigator.pop(ctx, false),
            ),
          );
        },
      ),
    );

    final groupName = nameCtrl.text.trim();
    nameCtrl.dispose();
    filterCtrl.dispose();

    if (saved == true && groupName.isNotEmpty) {
      await widget.onSaveGroup(
        id: existing?.id,
        name: groupName,
        domains: selected.toList(),
      );
      await _reload();
    }
  }

  Future<void> _addAlias() async {
    final alias = _aliasCtrl.text.trim();
    final canonical = _canonicalCtrl.text.trim();
    if (alias.isEmpty || canonical.isEmpty) return;
    await widget.onSaveAlias(aliasDomain: alias, canonicalDomain: canonical);
    _aliasCtrl.clear();
    _canonicalCtrl.clear();
    await _reload();
  }

  Future<void> _openAliasEditor(String oldAlias, String oldCanonical) async {
    final aliasCtrl = TextEditingController(text: oldAlias);
    final canonicalCtrl = TextEditingController(text: oldCanonical);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppDialog(
        size: AppDialogSize.medium,
        title: Text('Edit Domain Alias'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: aliasCtrl,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Alias domain'),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: canonicalCtrl,
                decoration: const InputDecoration(labelText: 'Main domain'),
                onSubmitted: (_) => Navigator.pop(ctx, true),
              ),
            ],
          ),
        ),
        actions: buildDialogActions(
          context: ctx,
          confirmLabel: 'Save',
          onConfirm: () => Navigator.pop(ctx, true),
          onCancel: () => Navigator.pop(ctx, false),
        ),
      ),
    );

    final newAlias = aliasCtrl.text.trim();
    final newCanonical = canonicalCtrl.text.trim();
    aliasCtrl.dispose();
    canonicalCtrl.dispose();

    if (saved == true && newAlias.isNotEmpty && newCanonical.isNotEmpty) {
      if (newAlias.toLowerCase() != oldAlias.toLowerCase()) {
        await widget.onDeleteAlias(oldAlias);
      }
      await widget.onSaveAlias(
        aliasDomain: newAlias,
        canonicalDomain: newCanonical,
      );
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      size: AppDialogSize.large,
      title: Row(
        children: [
          const Text('Manage Domains'),
          const Spacer(),
          _TabButton(
            label: 'Groups (${_groups.length})',
            selected: _tabIndex == 0,
            onTap: () => setState(() => _tabIndex = 0),
          ),
          const SizedBox(width: AppSpacing.sm),
          _TabButton(
            label: 'Aliases (${_aliases.length})',
            selected: _tabIndex == 1,
            onTap: () => setState(() => _tabIndex = 1),
          ),
          const SizedBox(width: AppSpacing.sm),
          _TabButton(
            label:
                'Param Rules (${_paramRules.values.fold<int>(0, (sum, m) => sum + m.length)})',
            selected: _tabIndex == 2,
            onTap: () => setState(() => _tabIndex = 2),
          ),
        ],
      ),
      content: SizedBox(
        width: 580,
        height: 440,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_tabIndex == 0) ...[
              AppButton.textIcon(
                onPressed: () => _openGroupEditor(),
                icon: const PhosphorIcon(PhosphorIconsBold.plus, size: 16),
                label: const Text('New Group'),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            Expanded(
              child: switch (_tabIndex) {
                0 => _buildGroupsTab(),
                1 => _buildAliasesTab(),
                _ => _buildParamRulesTab(),
              },
            ),
          ],
        ),
      ),
      actions: [
        AppButton.text(
          textColor: AppColors.neutral11,
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }

  Widget _manageListTile({
    required Object icon,
    required Color iconColor,
    double iconSize = 22,
    required String title,
    String? subtitle,
    int subtitleMaxLines = 1,
    required List<Widget> actions,
  }) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      leading: PhosphorIcon(icon, size: iconSize, color: iconColor),
      title: Text(
        title,
        style: AppTypography.caption.copyWith(
          color: AppColors.neutral12.withValues(alpha: 0.85),
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              maxLines: subtitleMaxLines,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(color: AppColors.neutral10),
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.xxs,
        children: actions,
      ),
    );
  }

  Widget _buildGroupsTab() {
    if (_groups.isEmpty) {
      return Center(
        child: Text(
          'No domain groups yet. Create one like "Social Media" or "News".',
          style: AppTypography.caption.copyWith(color: AppColors.neutral10),
        ),
      );
    }

    return Material(
      clipBehavior: Clip.antiAlias,
      child: ListView.separated(
        itemCount: _groups.length,
        separatorBuilder: (_, _) =>
            const Divider(height: 2, color: AppColors.neutral6),
        itemBuilder: (_, idx) {
          final g = _groups[idx];
          return _manageListTile(
            icon: PhosphorIconsDuotone.squaresFour,
            iconColor: AppColors.info,
            iconSize: 28,
            title: '${g.name} (${plural(g.linkCount, 'link')})',
            subtitle: g.domains.isEmpty
                ? 'No domains linked'
                : g.domains.join(', '),
            subtitleMaxLines: 2,
            actions: [
              AppIconButton(
                icon: const PhosphorIcon(
                  PhosphorIconsRegular.pencil,
                  size: 20,
                  color: AppColors.neutral10,
                ),
                tooltip: 'Edit group',
                onPressed: () => _openGroupEditor(g),
              ),
              AppIconButton(
                icon: const PhosphorIcon(
                  PhosphorIconsRegular.trash,
                  size: 20,
                  color: AppColors.neutral10,
                ),
                tooltip: 'Delete group',
                onPressed: () async {
                  await widget.onDeleteGroup(g.id);
                  await _reload();
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAliasesTab() {
    final entries = _aliases.entries.toList();
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: AppTextField(
                controller: _aliasCtrl,
                size: AppFieldSize.small,
                decoration: const InputDecoration(
                  hintText: 'Alias (e.g. youtu.be)',
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: PhosphorIcon(
                PhosphorIconsRegular.arrowRight,
                size: 16,
                color: AppColors.neutral10,
              ),
            ),
            Expanded(
              child: AppTextField(
                controller: _canonicalCtrl,
                size: AppFieldSize.small,
                decoration: const InputDecoration(
                  hintText: 'Main (e.g. youtube.com)',
                ),
                onSubmitted: (_) => _addAlias(),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            AppButton.outlined(
              size: AppButtonSize.small,
              onPressed: _addAlias,
              child: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: entries.isEmpty
              ? Center(
                  child: Text(
                    'No domain aliases configured.',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.neutral10,
                    ),
                  ),
                )
              : Material(
                  clipBehavior: Clip.antiAlias,
                  child: ListView.separated(
                    itemCount: entries.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 2, color: AppColors.neutral6),
                    itemBuilder: (_, idx) {
                      final e = entries[idx];
                      return _manageListTile(
                        icon: PhosphorIconsDuotone.gitMerge,
                        iconColor: AppColors.info,
                        title: '${e.key}  →  ${e.value}',
                        actions: [
                          AppIconButton(
                            icon: const PhosphorIcon(
                              PhosphorIconsRegular.pencil,
                              size: 20,
                              color: AppColors.neutral10,
                            ),
                            tooltip: 'Edit alias',
                            onPressed: () => _openAliasEditor(e.key, e.value),
                          ),
                          AppIconButton(
                            icon: const PhosphorIcon(
                              PhosphorIconsRegular.trash,
                              size: 20,
                              color: AppColors.neutral10,
                            ),
                            tooltip: 'Delete alias',
                            onPressed: () async {
                              await widget.onDeleteAlias(e.key);
                              await _reload();
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildParamRulesTab() {
    // Precomputed in initState/_reload so build() never re-sorts or reallocates.
    final entries = _paramRuleEntries;

    if (entries.isEmpty) {
      return Center(
        child: Text(
          'No remembered domain parameter rules yet.\nCheck "Remember for domain" when opening or copying a tracked URL.',
          textAlign: TextAlign.center,
          style: AppTypography.caption.copyWith(color: AppColors.neutral9),
        ),
      );
    }

    return ListView.separated(
      itemCount: entries.length,
      separatorBuilder: (_, _) =>
          const Divider(height: 2, color: AppColors.neutral6),
      itemBuilder: (_, index) {
        final item = entries[index];
        final isStrip = item.action == DbConstants.paramActionStrip;
        return _manageListTile(
          icon: PhosphorIconsDuotone.slidersHorizontal,
          iconColor: isStrip ? AppColors.primary9 : AppColors.info,
          title: '${item.domain}  ·  ?${item.param}',
          subtitle: isStrip
              ? 'Always strip this parameter'
              : 'Always keep this parameter',
          actions: [
            AppButton.outlined(
              size: AppButtonSize.small,
              onPressed: widget.onSaveParamRule == null
                  ? null
                  : () async {
                      await widget.onSaveParamRule!(
                        domain: item.domain,
                        paramName: item.param,
                        action: isStrip
                            ? DbConstants.paramActionKeep
                            : DbConstants.paramActionStrip,
                      );
                      await _reload();
                    },
              child: Text(isStrip ? 'Switch to Keep' : 'Switch to Strip'),
            ),
            AppIconButton(
              icon: const PhosphorIcon(
                PhosphorIconsRegular.trash,
                size: 20,
                color: AppColors.neutral10,
              ),
              tooltip: 'Delete rule',
              onPressed: widget.onDeleteParamRule == null
                  ? null
                  : () async {
                      await widget.onDeleteParamRule!(
                        domain: item.domain,
                        paramName: item.param,
                      );
                      await _reload();
                    },
            ),
          ],
        );
      },
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppChoiceChip(
      size: AppChipSize.large,
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}
