import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Collapsible sidebar sliver group with a sticky header and optional
/// Manage / Add action buttons.
class StickySidebarSection extends StatelessWidget {
  const StickySidebarSection({
    super.key,
    required this.title,
    required this.expanded,
    required this.onToggleExpand,
    required this.itemCount,
    required this.itemBuilder,
    this.onAdd,
    this.onViewAll,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
  });

  final String title;
  final bool expanded;
  final VoidCallback onToggleExpand;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final VoidCallback? onAdd;
  final VoidCallback? onViewAll;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: padding,
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _StickySectionHeaderDelegate(
              child: _SectionLabel(
                title: title,
                expanded: expanded,
                onToggleExpand: onToggleExpand,
                onAdd: onAdd,
                onViewAll: onViewAll,
              ),
            ),
          ),
          if (expanded)
            SliverList.builder(itemCount: itemCount, itemBuilder: itemBuilder),
        ],
      ),
    );
  }
}

class _StickySectionHeaderDelegate extends SliverPersistentHeaderDelegate {
  _StickySectionHeaderDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 36;

  @override
  double get maxExtent => 36;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: AppColors.neutral2,
      alignment: Alignment.centerLeft,
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _StickySectionHeaderDelegate oldDelegate) =>
      oldDelegate.child != child;
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.title,
    required this.expanded,
    required this.onToggleExpand,
    this.onAdd,
    this.onViewAll,
  });

  final String title;
  final bool expanded;
  final VoidCallback onToggleExpand;
  final VoidCallback? onAdd;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onToggleExpand,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            borderRadius: BorderRadius.circular(AppSpacing.xxs),
            child: PhosphorIcon(
              expanded
                  ? PhosphorIconsRegular.caretDown
                  : PhosphorIconsRegular.caretRight,
              size: 15,
              color: AppColors.neutral9,
            ),
          ),
          const SizedBox(width: AppSpacing.xxs),
          InkWell(
            onTap: onToggleExpand,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            borderRadius: BorderRadius.circular(AppSpacing.xxs),
            child: Text(
              title.toUpperCase(),
              style: AppTypography.tagline.copyWith(
                color: AppColors.neutral10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const Spacer(),
          if (onViewAll != null)
            Tooltip(
              message: 'Manage',
              child: InkWell(
                onTap: onViewAll,
                borderRadius: BorderRadius.circular(AppSpacing.xxs),
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: PhosphorIcon(
                    PhosphorIconsFill.pencilSimple,
                    size: 14,
                    color: AppColors.neutral9,
                  ),
                ),
              ),
            ),
          if (onAdd != null)
            InkWell(
              onTap: onAdd,
              borderRadius: BorderRadius.circular(AppSpacing.xxs),
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: PhosphorIcon(
                  PhosphorIconsBold.plus,
                  size: 15,
                  color: AppColors.neutral10,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
