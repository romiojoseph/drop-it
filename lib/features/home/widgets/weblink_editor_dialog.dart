import 'package:material_ui/material_ui.dart';

import '../../../core/utils/url_metadata_fetcher.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/collection_model.dart';
import '../../../data/models/tag_model.dart';
import '../../../data/models/weblink.dart';
import '../state/weblink_form_controller.dart';
import 'weblink_form_fields.dart';

export '../state/weblink_form_controller.dart' show WeblinkFormResult;

/// Dialog for creating or editing a weblink, with optional pre-filled [initialUrl]
/// that automatically fetches page metadata on open.
class WeblinkEditorDialog extends StatefulWidget {
  const WeblinkEditorDialog({
    super.key,
    this.existing,
    this.initialUrl,
    this.initialTitle,
    this.initialDescription,
    this.initialCategory,
    this.initialCollectionId,
    required this.collections,
    required this.tags,
    this.metadataFetcher,
    this.domainRules = const {},
  });

  final Weblink? existing;
  final String? initialUrl;
  final String? initialTitle;
  final String? initialDescription;
  final String? initialCategory;
  final int? initialCollectionId;
  final List<CollectionModel> collections;
  final List<TagModel> tags;
  final Future<UrlMetadata?> Function(String url)? metadataFetcher;
  final Map<String, Map<String, String>> domainRules;

  @override
  State<WeblinkEditorDialog> createState() => _WeblinkEditorDialogState();
}

class _WeblinkEditorDialogState extends State<WeblinkEditorDialog> {
  late final WeblinkFormController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WeblinkFormController(
      debounceDuration: const Duration(milliseconds: 450),
      fallbackFetchError:
          'Could not fetch page metadata (you can fill it manually).',
      metadataFetcher: widget.metadataFetcher,
    );
    _controller.domainRules = widget.domainRules;
    _controller.loadFromWeblink(
      widget.existing,
      initialUrl: widget.initialUrl,
      initialTitle: widget.initialTitle,
      initialDescription: widget.initialDescription,
      initialCategory: widget.initialCategory,
      initialCollectionId: widget.initialCollectionId,
      collections: widget.collections,
      tags: widget.tags,
      markExtensionFilled: true,
    );

    final e = widget.existing;
    if (e == null &&
        widget.initialUrl != null &&
        widget.initialUrl!.trim().isNotEmpty &&
        (widget.initialTitle == null || widget.initialTitle!.trim().isEmpty)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.fetchMetadata(overwrite: false);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final result = _controller.buildResult();
    if (result == null) return;
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;

    return AppDialog(
      size: AppDialogSize.large,
      title: Text(isEditing ? 'Edit Weblink' : 'Add Weblink'),
      content: SizedBox(
        width: 580,
        child: SingleChildScrollView(
          child: WeblinkFormFields(
            controller: _controller,
            autofocusUrl: !isEditing && widget.initialUrl == null,
          ),
        ),
      ),
      actions: [
        AppButton.text(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        AppButton(
          onPressed: _submit,
          child: Text(isEditing ? 'Save Changes' : 'Save Link'),
        ),
      ],
    );
  }
}
