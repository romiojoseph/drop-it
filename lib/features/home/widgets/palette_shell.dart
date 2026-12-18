import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';

/// Entry rendered inside a [PaletteShell].
class PaletteItem<T> {
  const PaletteItem({
    required this.icon,
    this.iconColor = AppColors.neutral10,
    required this.title,
    required this.subtitle,
    this.badgeText,
    required this.value,
  });

  final Object icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String? badgeText;
  final T value;
}

/// Shared searchable modal palette scaffold used by command and domain palettes.
class PaletteShell<T> extends StatelessWidget {
  const PaletteShell({
    super.key,
    required this.controller,
    required this.hintText,
    required this.emptyText,
    required this.items,
    required this.onChanged,
    required this.onSelect,
    this.loading = false,
    this.headerTrailing,
    this.width = 580,
    this.height = 460,
  });

  final TextEditingController controller;
  final String hintText;
  final String emptyText;
  final List<PaletteItem<T>> items;
  final ValueChanged<String> onChanged;
  final ValueChanged<T> onSelect;
  final bool loading;
  final Widget? headerTrailing;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final searchField = AppTextField(
      controller: controller,
      autofocus: true,
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: const PhosphorIcon(PhosphorIconsRegular.magnifyingGlass),
        suffixIcon: loading
            ? const Padding(
                padding: EdgeInsets.all(AppSpacing.sm),
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : null,
      ),
      onChanged: onChanged,
      onSubmitted: (_) {
        if (items.isNotEmpty) {
          onSelect(items.first.value);
        }
      },
    );

    return AppModal(
      size: AppModalSize.large,
      child: SizedBox(
        width: width,
        height: height,
        child: Column(
          children: [
            Padding(
              padding: AppSpacing.paddingMd,
              child: headerTrailing == null
                  ? searchField
                  : Row(
                      children: [
                        Expanded(child: searchField),
                        const SizedBox(width: AppSpacing.xs),
                        headerTrailing!,
                      ],
                    ),
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Text(
                        emptyText,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.neutral10,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (_, idx) {
                        final item = items[idx];
                        return ListTile(
                          dense: true,
                          leading: PhosphorIcon(
                            item.icon,
                            size: 40,
                            color: item.iconColor,
                          ),
                          title: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.neutral12.withValues(alpha: 0.80),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            item.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.label.copyWith(
                              color: AppColors.neutral10,
                            ),
                          ),
                          trailing: item.badgeText == null
                              ? null
                              : AppBadge(
                                  label: item.badgeText!,
                                  variant: AppBadgeVariant.neutral,
                                ),
                          onTap: () => onSelect(item.value),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
