import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../widgets/empty_state.dart';

/// Shared 6-column management grid with optional empty and no-match states.
class ManageGridView<T> extends StatelessWidget {
  const ManageGridView({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.emptyState,
    this.spacing = AppSpacing.sm,
  });

  final List<T> items;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final EmptyState? emptyState;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty && emptyState != null) {
      return emptyState!;
    }

    return GridView.builder(
      padding: const EdgeInsets.only(
        left: AppSpacing.lg,
        top: AppSpacing.xxs,
        right: AppSpacing.lg,
        bottom: AppSpacing.lg,
      ),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 6,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
        childAspectRatio: 1.2,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => itemBuilder(context, items[index]),
    );
  }
}
