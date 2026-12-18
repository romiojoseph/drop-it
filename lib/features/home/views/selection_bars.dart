import 'package:material_ui/material_ui.dart';

import '../state/sidebar_selection.dart';
import '../widgets/bulk_action_bar.dart';

/// Contextual bulk-selection bar parameterized by the active [NavMode].
class HomeSelectionBar extends StatelessWidget {
  const HomeSelectionBar({
    super.key,
    required this.selection,
    required this.selectedCount,
    required this.webLinksCount,
    required this.collectionsCount,
    required this.tagsCount,
    required this.onSelectAllWeblinks,
    required this.onSelectAllCollections,
    required this.onSelectAllTags,
    required this.onClearSelection,
    required this.onBulkCategory,
    required this.onBulkCollections,
    required this.onBulkTags,
    required this.onBulkTrashWeblinks,
    required this.onBulkTrashCollections,
    required this.onBulkTrashTags,
  });

  final SidebarSelection selection;
  final int selectedCount;
  final int webLinksCount;
  final int collectionsCount;
  final int tagsCount;
  final VoidCallback onSelectAllWeblinks;
  final VoidCallback onSelectAllCollections;
  final VoidCallback onSelectAllTags;
  final VoidCallback onClearSelection;
  final ValueChanged<String> onBulkCategory;
  final VoidCallback onBulkCollections;
  final VoidCallback onBulkTags;
  final VoidCallback onBulkTrashWeblinks;
  final VoidCallback onBulkTrashCollections;
  final VoidCallback onBulkTrashTags;

  @override
  Widget build(BuildContext context) {
    if (selectedCount == 0) return const SizedBox.shrink();

    if (selection.isWeblinksView) {
      return BulkActionBar(
        selectedCount: selectedCount,
        totalCount: webLinksCount,
        onSelectAll: onSelectAllWeblinks,
        onClearSelection: onClearSelection,
        onBulkCategory: onBulkCategory,
        onBulkCollections: onBulkCollections,
        onBulkTags: onBulkTags,
        onBulkTrash: onBulkTrashWeblinks,
      );
    }

    if (selection.mode == NavMode.collectionsOverview) {
      return BulkActionBar(
        selectedCount: selectedCount,
        totalCount: collectionsCount,
        onSelectAll: onSelectAllCollections,
        onClearSelection: onClearSelection,
        onBulkTrash: onBulkTrashCollections,
      );
    }

    if (selection.mode == NavMode.tagsOverview) {
      return BulkActionBar(
        selectedCount: selectedCount,
        totalCount: tagsCount,
        onSelectAll: onSelectAllTags,
        onClearSelection: onClearSelection,
        onBulkTrash: onBulkTrashTags,
      );
    }

    return const SizedBox.shrink();
  }
}
