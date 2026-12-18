import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';

/// Builds the standard Cancel + spacer + confirm action list for dialogs.
List<Widget> buildDialogActions({
  required BuildContext context,
  required String confirmLabel,
  required VoidCallback? onConfirm,
  String cancelLabel = 'Cancel',
  VoidCallback? onCancel,
  bool isDanger = false,
}) {
  return [
    AppButton.text(
      textColor: AppColors.neutral11,
      onPressed: onCancel ?? () => Navigator.pop(context),
      child: Text(cancelLabel),
    ),
    const Spacer(),
    if (isDanger)
      AppButton.danger(
        textColor: AppColors.neutral12,
        onPressed: onConfirm,
        child: Text(confirmLabel),
      )
    else
      AppButton(
        onPressed: onConfirm,
        child: Text(confirmLabel),
      ),
  ];
}
