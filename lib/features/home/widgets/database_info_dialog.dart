import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/widgets/widgets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Dialog showing the SQLite database path, folder opener, and one-click
/// integrity check & orphan cleanup.
class DatabaseInfoDialog extends StatefulWidget {
  const DatabaseInfoDialog({
    super.key,
    required this.dbPath,
    required this.onCheckAndRepair,
  });

  final String dbPath;
  final Future<({bool isHealthy, int orphansRemoved})> Function()
  onCheckAndRepair;

  @override
  State<DatabaseInfoDialog> createState() => _DatabaseInfoDialogState();
}

class _DatabaseInfoDialogState extends State<DatabaseInfoDialog> {
  bool _checking = false;
  String? _statusMessage;
  bool _isError = false;

  String _formatFileSize() {
    final file = File(widget.dbPath);
    if (!file.existsSync()) return 'Not created yet';
    final bytes = file.lengthSync();
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> _openFolder() async {
    final dir = p.dirname(widget.dbPath);
    if (Platform.isWindows) {
      await Process.run('explorer.exe', [dir]);
    }
  }

  Future<void> _runCheck() async {
    setState(() {
      _checking = true;
      _statusMessage = null;
    });
    final res = await widget.onCheckAndRepair();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _isError = !res.isHealthy;
      if (res.isHealthy) {
        _statusMessage = res.orphansRemoved > 0
            ? 'Database is healthy. Cleaned ${res.orphansRemoved} orphan links.'
            : 'Database is healthy. No issues found.';
      } else {
        _statusMessage = 'Integrity check reported an issue with the file.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      size: AppDialogSize.medium,
      title: Text('Database & Storage'),
      content: SizedBox(
        width: 500,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Database File (${_formatFileSize()})',
              style: AppTypography.body.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.neutral11,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Material(
              color: AppColors.neutral1,
              shape: ContinuousRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.xl),
                side: const BorderSide(color: AppColors.neutral4, width: 2),
              ),
              clipBehavior: Clip.antiAlias,
              child: Container(
                width: double.infinity,
                padding: AppSpacing.paddingMd,
                child: SelectableText(
                  widget.dbPath,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.neutral12,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                AppButton.outlinedIcon(
                  onPressed: _openFolder,
                  icon: const PhosphorIcon(
                    PhosphorIconsDuotone.folderOpen,
                    size: 16,
                  ),
                  label: const Text('Open Folder'),
                ),
                const SizedBox(width: AppSpacing.xs),
                AppButton.outlinedIcon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: widget.dbPath));
                    if (!mounted) return;
                    setState(() {
                      _isError = false;
                      _statusMessage = 'Path copied to clipboard.';
                    });
                  },
                  icon: const PhosphorIcon(PhosphorIconsRegular.copy, size: 16),
                  label: const Text('Copy Path'),
                ),
                const Spacer(),
                AppButton.icon(
                  onPressed: _checking ? null : _runCheck,
                  icon: _checking
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const PhosphorIcon(
                          PhosphorIconsFill.sealCheck,
                          size: 16,
                        ),
                  label: const Text('Check & Repair'),
                ),
              ],
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                _statusMessage!,
                style: AppTypography.caption.copyWith(
                  color: _isError ? AppColors.error : AppColors.success,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        AppButton.text(
          textColor: AppColors.neutral11,
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
