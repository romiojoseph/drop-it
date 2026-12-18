import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import 'dialog_actions.dart';

/// Reusable single-field dialog for creating or renaming named items
/// such as collections and tags.
class NameDialog extends StatefulWidget {
  const NameDialog({
    super.key,
    required this.title,
    required this.hintText,
    required this.submitLabel,
    this.initialValue = '',
    this.width = 340,
  });

  final String title;
  final String hintText;
  final String submitLabel;
  final String initialValue;
  final double width;

  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _ctrl.text.trim();
    if (value.isEmpty) return;
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      size: AppDialogSize.small,
      title: Text(widget.title),
      content: SizedBox(
        width: widget.width,
        child: AppTextField(
          controller: _ctrl,
          autofocus: true,
          decoration: InputDecoration(hintText: widget.hintText),
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: buildDialogActions(
        context: context,
        confirmLabel: widget.submitLabel,
        onConfirm: _submit,
      ),
    );
  }
}
