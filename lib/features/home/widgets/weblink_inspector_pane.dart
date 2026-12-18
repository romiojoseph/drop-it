import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/url_metadata_fetcher.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/collection_model.dart';
import '../../../data/models/tag_model.dart';
import '../../../data/models/weblink.dart';
import '../state/weblink_form_controller.dart';
import 'side_inspector_pane.dart';
import 'weblink_form_fields.dart';

/// Right-hand inspector pane for viewing and editing a weblink without
/// leaving the links list.
class WeblinkInspectorPane extends StatefulWidget {
  const WeblinkInspectorPane({
    super.key,
    this.weblink,
    this.initialUrl,
    this.initialTitle,
    this.initialDescription,
    required this.collections,
    required this.tags,
    required this.onSave,
    this.onCreateCollection,
    this.onToggleStar,
    this.onToggleQueue,
    this.onOpenUrl,
    this.onCopyUrl,
    this.onTrash,
    required this.onClose,
    this.metadataFetcher,
    this.domainRules = const {},
  });

  final Weblink? weblink;
  final String? initialUrl;
  final String? initialTitle;
  final String? initialDescription;
  final List<CollectionModel> collections;
  final List<TagModel> tags;
  final Future<void> Function(WeblinkFormResult result) onSave;
  final Future<int?> Function(String title)? onCreateCollection;
  final VoidCallback? onToggleStar;
  final VoidCallback? onToggleQueue;
  final ValueChanged<String>? onOpenUrl;
  final ValueChanged<String>? onCopyUrl;
  final VoidCallback? onTrash;
  final VoidCallback onClose;
  final Future<UrlMetadata?> Function(String url)? metadataFetcher;
  final Map<String, Map<String, String>> domainRules;

  @override
  State<WeblinkInspectorPane> createState() => _WeblinkInspectorPaneState();
}

class _WeblinkInspectorPaneState extends State<WeblinkInspectorPane> {
  late final WeblinkFormController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WeblinkFormController(
      debounceDuration: const Duration(milliseconds: 500),
      fallbackFetchError: 'Could not fetch page metadata.',
      onCreateCollection: widget.onCreateCollection,
      metadataFetcher: widget.metadataFetcher,
    );
    _controller.domainRules = widget.domainRules;
    _loadFromWidget();
    if (widget.weblink == null &&
        widget.initialUrl != null &&
        widget.initialUrl!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.onUrlChanged(widget.initialUrl!);
      });
    }
  }

  @override
  void didUpdateWidget(covariant WeblinkInspectorPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.weblink?.id != widget.weblink?.id ||
        oldWidget.weblink?.updatedAt != widget.weblink?.updatedAt ||
        oldWidget.initialUrl != widget.initialUrl ||
        oldWidget.initialTitle != widget.initialTitle ||
        oldWidget.initialDescription != widget.initialDescription) {
      _loadFromWidget();
    } else if (oldWidget.tags != widget.tags ||
        oldWidget.collections != widget.collections) {
      _controller.syncTaxonomy(
        collections: widget.collections,
        tags: widget.tags,
      );
    }
    if (oldWidget.domainRules != widget.domainRules) {
      _controller.updateDomainRules(widget.domainRules);
    }
  }

  void _loadFromWidget() {
    _controller.loadFromWeblink(
      widget.weblink,
      initialUrl: widget.initialUrl,
      initialTitle: widget.initialTitle,
      initialDescription: widget.initialDescription,
      collections: widget.collections,
      tags: widget.tags,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    await _controller.submitWith(widget.onSave);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.weblink;
    final createdStr = w != null
        ? DateFormatter.formatLocal12Hr(w.createdAt)
        : '';
    final updatedStr = w != null
        ? DateFormatter.formatLocal12Hr(w.updatedAt)
        : '';

    return SideInspectorPane(
      title: w == null ? 'New Link' : 'Edit Link',
      headerActions: _buildHeaderActions(),
      onClose: widget.onClose,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WeblinkFormFields(controller: _controller),
          if (createdStr.isNotEmpty || updatedStr.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                if (createdStr.isNotEmpty)
                  Text(
                    'Created: $createdStr',
                    style: AppTypography.label.copyWith(
                      color: AppColors.neutral9,
                    ),
                  ),
                const Spacer(),
                if (updatedStr.isNotEmpty)
                  Text(
                    'Updated: $updatedStr',
                    style: AppTypography.label.copyWith(
                      color: AppColors.neutral9,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
      footer: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => Row(
          children: [
            AppButton.text(
              size: AppButtonSize.medium,
              textColor: AppColors.neutral11,
              onPressed: _loadFromWidget,
              child: const Text('Reset'),
            ),
            const Spacer(),
            AppButton(
              size: AppButtonSize.medium,
              loading: _controller.saving,
              onPressed: _controller.saving ? null : _handleSave,
              child: Text(
                widget.weblink == null ? 'Save Link' : 'Save Changes',
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildHeaderActions() {
    final w = widget.weblink;
    if (w == null) return const [];
    return [
      AppIconButton(
        icon: PhosphorIcon(
          w.isStarred ? PhosphorIconsFill.star : PhosphorIconsDuotone.star,
          size: 20,
          color: w.isStarred ? AppColors.primary9 : AppColors.neutral10,
        ),
        tooltip: w.isStarred ? 'Unstar' : 'Star',
        onPressed: widget.onToggleStar,
      ),
      AppIconButton(
        icon: PhosphorIcon(
          w.inQueue
              ? PhosphorIconsDuotone.checkSquareOffset
              : PhosphorIconsDuotone.listPlus,
          size: 20,
          color: w.inQueue ? AppColors.success : AppColors.neutral10,
        ),
        tooltip: w.inQueue
            ? 'Mark as Read (remove from queue)'
            : 'Add to Reading Queue',
        onPressed: widget.onToggleQueue,
      ),
      AppIconButton(
        icon: const PhosphorIcon(PhosphorIconsRegular.arrowSquareOut, size: 20),
        tooltip: 'Open in browser (Shift+Click for raw)',
        onPressed: () => widget.onOpenUrl?.call(_controller.urlCtrl.text),
      ),
      AppIconButton(
        icon: const PhosphorIcon(PhosphorIconsRegular.copy, size: 20),
        tooltip: 'Copy URL (Shift+Click for raw)',
        onPressed: () => widget.onCopyUrl?.call(_controller.urlCtrl.text),
      ),
      AppIconButton(
        icon: const PhosphorIcon(PhosphorIconsRegular.trash, size: 20),
        tooltip: 'Move to Trash',
        onPressed: widget.onTrash,
      ),
    ];
  }
}
