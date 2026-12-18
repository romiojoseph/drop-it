import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Bordered, constrained 2-column grid of selectable items used by collection
/// and tag pickers.
class CheckboxGrid extends StatelessWidget {
  const CheckboxGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.maxHeight = 220,
    this.crossAxisCount = 2,
    this.mainAxisExtent = 40,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double maxHeight;
  final int crossAxisCount;
  final double mainAxisExtent;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.neutral1,
      shape: ContinuousRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.xl),
        side: const BorderSide(color: AppColors.neutral4, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: GridView.builder(
          padding: const EdgeInsets.all(AppSpacing.xs),
          shrinkWrap: true,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisExtent: mainAxisExtent,
            crossAxisSpacing: AppSpacing.xxs,
          ),
          itemCount: itemCount,
          itemBuilder: itemBuilder,
        ),
      ),
    );
  }
}
